create table public.animal_daily_feed (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  animal_id uuid not null references public.animals(id),
  feed_date date not null,
  item_key text not null,
  quantity numeric(10,2) not null check (quantity >= 0),
  -- Copied in at write time (not looked up from feed_rates later), so a
  -- historical day's cost stays correct even after the rate changes.
  rate_per_unit numeric(12,2) not null check (rate_per_unit >= 0),
  total_cost numeric(12,2) generated always as (quantity * rate_per_unit) stored,
  notes text,
  created_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (farm_id, animal_id, feed_date, item_key)
);

create index animal_daily_feed_farm_date_idx on public.animal_daily_feed(farm_id, feed_date);
create index animal_daily_feed_animal_date_idx on public.animal_daily_feed(animal_id, feed_date);

create trigger animal_daily_feed_set_updated_at
  before update on public.animal_daily_feed
  for each row execute function public.set_updated_at();

alter table public.animal_daily_feed enable row level security;

create policy animal_daily_feed_select_farm on public.animal_daily_feed
  for select using (farm_id = current_farm_id());
create policy animal_daily_feed_insert_farm on public.animal_daily_feed
  for insert with check (farm_id = current_farm_id());
create policy animal_daily_feed_update_farm on public.animal_daily_feed
  for update using (farm_id = current_farm_id()) with check (farm_id = current_farm_id());
create policy animal_daily_feed_delete_admin on public.animal_daily_feed
  for delete using (farm_id = current_farm_id() and is_admin());
