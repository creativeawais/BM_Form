create table public.customers (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  name text not null,
  phone text,
  address text,
  default_milk_price numeric(12,2),
  daily_qty numeric(10,2),
  opening_balance numeric(12,2) not null default 0,
  notes text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  created_by uuid references auth.users(id) on delete set null default auth.uid()
);

create index customers_farm_id_idx on public.customers(farm_id);

create trigger customers_set_updated_at
  before update on public.customers
  for each row execute function public.set_updated_at();

create table public.milk_sales (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  customer_id uuid not null references public.customers(id),
  sale_date date not null,
  quantity numeric(10,2) not null check (quantity > 0),
  price_per_litre numeric(12,2) not null check (price_per_litre >= 0),
  total_amount numeric(12,2) generated always as (quantity * price_per_litre) stored,
  received_amount numeric(12,2) not null default 0 check (received_amount >= 0),
  payment_status text not null default 'pending'
    check (payment_status in ('paid','partial','pending','credit')),
  payment_method text check (payment_method in ('cash','bank','easypaisa','jazzcash','other')),
  notes text,
  created_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index milk_sales_farm_id_idx on public.milk_sales(farm_id);
create index milk_sales_customer_id_idx on public.milk_sales(customer_id);
create index milk_sales_sale_date_idx on public.milk_sales(sale_date);

create trigger milk_sales_set_updated_at
  before update on public.milk_sales
  for each row execute function public.set_updated_at();

create table public.customer_payments (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  customer_id uuid not null references public.customers(id),
  payment_date date not null default current_date,
  amount numeric(12,2) not null check (amount > 0),
  payment_method text check (payment_method in ('cash','bank','easypaisa','jazzcash','other')),
  notes text,
  created_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now()
);

create index customer_payments_farm_id_idx on public.customer_payments(farm_id);
create index customer_payments_customer_id_idx on public.customer_payments(customer_id);
create index customer_payments_payment_date_idx on public.customer_payments(payment_date);
