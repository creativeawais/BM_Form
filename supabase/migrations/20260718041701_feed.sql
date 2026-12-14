create table public.feed_items (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  name text not null,
  feed_type text not null
    check (feed_type in ('green_fodder','dry_fodder','wanda','bhoosa','maize','khal','mineral_mix','other')),
  unit text not null,
  current_stock numeric(10,2) not null default 0,
  min_stock_level numeric(10,2),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index feed_items_farm_id_idx on public.feed_items(farm_id);

create trigger feed_items_set_updated_at
  before update on public.feed_items
  for each row execute function public.set_updated_at();

create table public.feed_purchases (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  feed_item_id uuid not null references public.feed_items(id),
  purchase_date date not null,
  supplier text,
  quantity numeric(10,2) not null check (quantity > 0),
  unit text,
  price_per_unit numeric(12,2) not null check (price_per_unit >= 0),
  total_cost numeric(12,2) generated always as (quantity * price_per_unit) stored,
  payment_status text check (payment_status in ('paid','partial','pending','credit')),
  receipt_url text,
  notes text,
  created_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now()
);

create index feed_purchases_farm_id_idx on public.feed_purchases(farm_id);
create index feed_purchases_feed_item_id_idx on public.feed_purchases(feed_item_id);
create index feed_purchases_purchase_date_idx on public.feed_purchases(purchase_date);

create table public.feed_usage (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  feed_item_id uuid not null references public.feed_items(id),
  usage_date date not null,
  quantity_used numeric(10,2) not null check (quantity_used > 0),
  notes text,
  created_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now()
);

create index feed_usage_farm_id_idx on public.feed_usage(farm_id);
create index feed_usage_feed_item_id_idx on public.feed_usage(feed_item_id);
create index feed_usage_usage_date_idx on public.feed_usage(usage_date);
