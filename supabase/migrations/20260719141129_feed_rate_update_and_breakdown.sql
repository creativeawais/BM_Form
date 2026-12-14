-- Atomically deactivates the current active rate row and inserts the new
-- one, so the two-step "insert new row, flip old row inactive" rate-history
-- pattern from feed_rates never has a client-visible window where an item
-- has zero active rows (which two separate REST calls could leave behind on
-- a mid-sequence failure). SECURITY INVOKER (default) -- RLS on feed_rates
-- already scopes every read/write to current_farm_id(), so no elevation is
-- needed here.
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
    farm_id, item_key, item_name_urdu, default_qty, unit, rate_per_unit, effective_from, is_active
  )
  select fid, item_key, item_name_urdu, p_qty, unit, p_rate, current_date, true
  from public.feed_rates
  where farm_id = fid and item_key = p_item_key
  order by effective_from desc
  limit 1
  returning * into new_row;

  return new_row;
end;
$$;

revoke execute on function public.update_feed_rate(text, numeric, numeric) from public;
revoke execute on function public.update_feed_rate(text, numeric, numeric) from anon;
grant execute on function public.update_feed_rate(text, numeric, numeric) to authenticated;

-- Per-animal, per-item lifetime feed cost totals -- single aggregated query
-- (not raw rows) backing both the animal profile's اخراجات tab and the
-- "جانور کے حساب سے" feed records tab. item_name_urdu comes from whichever
-- feed_rates row is currently active for that item (falls back to the item
-- key itself if a rate row was somehow never seeded).
create or replace function public.animal_feed_cost_breakdown(p_animal_id uuid)
returns table (
  item_key text,
  item_name_urdu text,
  total_qty numeric,
  total_cost numeric
)
language sql
stable
set search_path = public
as $$
  select
    f.item_key,
    coalesce(max(r.item_name_urdu), f.item_key) as item_name_urdu,
    sum(f.quantity) as total_qty,
    sum(f.total_cost) as total_cost
  from public.animal_daily_feed f
  left join public.feed_rates r
    on r.farm_id = f.farm_id and r.item_key = f.item_key and r.is_active
  where f.animal_id = p_animal_id
  group by f.item_key;
$$;

revoke execute on function public.animal_feed_cost_breakdown(uuid) from public;
revoke execute on function public.animal_feed_cost_breakdown(uuid) from anon;
grant execute on function public.animal_feed_cost_breakdown(uuid) to authenticated;
