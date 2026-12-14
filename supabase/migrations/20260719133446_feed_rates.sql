create table public.feed_rates (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  item_key text not null,
  item_name_urdu text not null,
  default_qty numeric(10,2) not null default 0,
  unit text not null,
  rate_per_unit numeric(12,2) not null default 0,
  effective_from date not null default current_date,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index feed_rates_farm_id_idx on public.feed_rates(farm_id);
create index feed_rates_item_key_idx on public.feed_rates(item_key);

-- Rate-history friendly: only one ACTIVE row per item at a time. To change a
-- rate, insert a new row with a new effective_from and flip the old row's
-- is_active to false first -- this partial unique index enforces exactly
-- that (a second concurrent active row for the same item can't be inserted).
create unique index feed_rates_active_item_unique on public.feed_rates(farm_id, item_key) where is_active;

create trigger feed_rates_set_updated_at
  before update on public.feed_rates
  for each row execute function public.set_updated_at();

-- Returns the currently active rate for an item, scoped to the caller's farm.
create or replace function public.current_feed_rate(p_item_key text)
returns numeric
language sql
stable
set search_path = public
as $$
  select rate_per_unit from public.feed_rates
  where farm_id = current_farm_id() and item_key = p_item_key and is_active
  limit 1;
$$;

revoke execute on function public.current_feed_rate(text) from public;
revoke execute on function public.current_feed_rate(text) from anon;
grant execute on function public.current_feed_rate(text) to authenticated;

alter table public.feed_rates enable row level security;

create policy feed_rates_select_farm on public.feed_rates
  for select using (farm_id = current_farm_id());
create policy feed_rates_insert_farm on public.feed_rates
  for insert with check (farm_id = current_farm_id());
create policy feed_rates_update_farm on public.feed_rates
  for update using (farm_id = current_farm_id()) with check (farm_id = current_farm_id());
create policy feed_rates_delete_admin on public.feed_rates
  for delete using (farm_id = current_farm_id() and is_admin());

-- Seed the two fixed-dose supplements + white gold (rate set later in-app)
-- and the two manually-entered items (silage, wanda).
do $do$
declare
  fid uuid;
begin
  select id into fid from public.farms order by created_at limit 1;

  insert into public.feed_rates (farm_id, item_key, item_name_urdu, default_qty, unit, rate_per_unit, effective_from, is_active)
  values
    (fid, 'sodium', 'سوڈیم', 100, 'gram', 0, current_date, true),
    (fid, 'calcium', 'کیلشیم', 100, 'gram', 0, current_date, true),
    (fid, 'white_gold', 'وائٹ گولڈ', 100, 'gram', 0, current_date, true),
    (fid, 'silage', 'سیلج', 0, 'kg', 0, current_date, true),
    (fid, 'wanda', 'ونڈا', 0, 'kg', 0, current_date, true)
  on conflict (farm_id, item_key) where is_active do nothing;
end;
$do$;
