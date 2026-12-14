-- Client fix: Sodium/White Gold/Calcium/Wanda/Silage should be added
-- automatically every night just after midnight (Pakistan time) instead of
-- being entered by hand per animal. Reuses the existing feed_rates +
-- animal_daily_feed infrastructure rather than inventing new tables --
-- animal_daily_feed already has unique(farm_id, animal_id, feed_date,
-- item_key), which is exactly what makes this idempotent on reruns.
alter table public.feed_rates add column is_pooled boolean not null default false;

comment on column public.feed_rates.is_pooled is
  'When true, rate_per_unit is the TOTAL daily pool amount for this item (not a per-animal unit price) -- generate_daily_feed_costs() divides it evenly across that day''s active animals instead of charging it per animal directly. default_qty is fixed at 1 for pooled items (Wanda, Silage).';

-- update_feed_rate() must carry is_pooled forward into the new versioned row
-- it creates, or a farmer editing a pooled item's total (Wanda/Silage) would
-- silently flip it back to a per-animal-priced item on the very next edit.
create or replace function public.update_feed_rate(
  p_item_key text,
  p_rate numeric,
  p_qty numeric
)
returns public.feed_rates
language plpgsql
set search_path = public
as $$
declare
  fid uuid := current_farm_id();
  new_row public.feed_rates;
begin
  update public.feed_rates
    set is_active = false
    where farm_id = fid and item_key = p_item_key and is_active;

  insert into public.feed_rates (
    farm_id, item_key, item_name_urdu, default_qty, unit, rate_per_unit, is_pooled, effective_from, is_active
  )
  select fid, item_key, item_name_urdu, p_qty, unit, p_rate, is_pooled, current_date, true
  from public.feed_rates
  where farm_id = fid and item_key = p_item_key
  order by effective_from desc
  limit 1
  returning * into new_row;

  return new_row;
end;
$$;

-- Seed the live rates the client gave, for every existing farm. Runs as a
-- raw migration (no auth.uid()/current_farm_id() session context), so it
-- mirrors update_feed_rate()'s deactivate-then-insert logic directly with an
-- explicit farm_id instead of calling that RPC.
do $do$
declare
  f record;
  t jsonb;
  v_targets jsonb := '[
    {"item_key":"sodium","rate":14,"qty":100,"pooled":false},
    {"item_key":"calcium","rate":10,"qty":100,"pooled":false},
    {"item_key":"white_gold","rate":64,"qty":100,"pooled":false},
    {"item_key":"wanda","rate":5000,"qty":1,"pooled":true},
    {"item_key":"silage","rate":2050,"qty":1,"pooled":true}
  ]'::jsonb;
begin
  for f in select id from public.farms loop
    for t in select * from jsonb_array_elements(v_targets) loop
      update public.feed_rates
        set is_active = false
        where farm_id = f.id and item_key = (t->>'item_key') and is_active;

      insert into public.feed_rates (farm_id, item_key, item_name_urdu, default_qty, unit, rate_per_unit, is_pooled, effective_from, is_active)
      select f.id, item_key, item_name_urdu, (t->>'qty')::numeric, unit, (t->>'rate')::numeric, (t->>'pooled')::boolean, current_date, true
      from public.feed_rates
      where farm_id = f.id and item_key = (t->>'item_key')
      order by effective_from desc
      limit 1;
    end loop;
  end loop;
end;
$do$;

-- The nightly automation itself. Mirrors generate_all_reminders()'s exact
-- pattern (SECURITY DEFINER, loop every farm -- there's no authenticated
-- caller at cron time, so current_farm_id() can't be used).
create or replace function public.generate_daily_feed_costs()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_date date := (now() at time zone 'Asia/Karachi')::date;
  f record;
  r record;
  v_active_count int;
  v_per_animal_rate numeric;
begin
  for f in select id from public.farms loop
    select count(*) into v_active_count
    from public.animals
    where farm_id = f.id and is_active and deleted_at is null;

    if v_active_count = 0 then
      continue;
    end if;

    for r in
      select item_key, default_qty, rate_per_unit, is_pooled
      from public.feed_rates
      where farm_id = f.id and is_active
    loop
      if r.is_pooled then
        v_per_animal_rate := r.rate_per_unit / v_active_count;
        insert into public.animal_daily_feed (farm_id, animal_id, feed_date, item_key, quantity, rate_per_unit)
        select f.id, a.id, v_date, r.item_key, 1, v_per_animal_rate
        from public.animals a
        where a.farm_id = f.id and a.is_active and a.deleted_at is null
        on conflict (farm_id, animal_id, feed_date, item_key) do nothing;
      else
        insert into public.animal_daily_feed (farm_id, animal_id, feed_date, item_key, quantity, rate_per_unit)
        select f.id, a.id, v_date, r.item_key, r.default_qty, r.rate_per_unit
        from public.animals a
        where a.farm_id = f.id and a.is_active and a.deleted_at is null
        on conflict (farm_id, animal_id, feed_date, item_key) do nothing;
      end if;
    end loop;
  end loop;
end;
$$;

revoke execute on function public.generate_daily_feed_costs() from public;
revoke execute on function public.generate_daily_feed_costs() from anon;
revoke execute on function public.generate_daily_feed_costs() from authenticated;

-- 19:05 UTC = 00:05 Asia/Karachi (the DB server itself runs on UTC).
select cron.schedule(
  'generate-daily-feed-costs',
  '5 19 * * *',
  $$select public.generate_daily_feed_costs();$$
);
