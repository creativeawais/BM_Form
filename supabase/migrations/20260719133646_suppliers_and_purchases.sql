create table public.suppliers (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  name text not null,
  company_name text,
  phone text,
  address text,
  opening_balance numeric(12,2) not null default 0,
  notes text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  created_by uuid references auth.users(id) on delete set null default auth.uid()
);

create index suppliers_farm_id_idx on public.suppliers(farm_id);

create trigger suppliers_set_updated_at
  before update on public.suppliers
  for each row execute function public.set_updated_at();

create table public.supplier_purchases (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  supplier_id uuid not null references public.suppliers(id),
  purchase_date date not null,
  item_name text not null,
  bag_count int not null check (bag_count > 0),
  -- NOT NULL beyond the spec's literal check list: total_quantity_kg is
  -- generated from this, so a null weight would silently make it null too.
  bag_weight_kg numeric(10,2) not null,
  total_quantity_kg numeric(10,2) generated always as (bag_count * bag_weight_kg) stored,
  price_per_bag numeric(12,2) not null check (price_per_bag >= 0),
  total_amount numeric(12,2) generated always as (bag_count * price_per_bag) stored,
  paid_amount numeric(12,2) not null default 0 check (paid_amount >= 0),
  payment_status text not null default 'pending' check (payment_status in ('paid', 'partial', 'pending')),
  receipt_url text,
  notes text,
  created_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index supplier_purchases_farm_id_idx on public.supplier_purchases(farm_id);
create index supplier_purchases_supplier_id_idx on public.supplier_purchases(supplier_id);
create index supplier_purchases_purchase_date_idx on public.supplier_purchases(purchase_date);

create trigger supplier_purchases_set_updated_at
  before update on public.supplier_purchases
  for each row execute function public.set_updated_at();

create table public.supplier_payments (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  supplier_id uuid not null references public.suppliers(id),
  purchase_id uuid references public.supplier_purchases(id),
  payment_date date not null default current_date,
  amount numeric(12,2) not null check (amount > 0),
  payment_method text check (payment_method in ('cash', 'bank', 'easypaisa', 'jazzcash', 'other')),
  notes text,
  created_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now()
);

create index supplier_payments_farm_id_idx on public.supplier_payments(farm_id);
create index supplier_payments_supplier_id_idx on public.supplier_payments(supplier_id);
create index supplier_payments_purchase_id_idx on public.supplier_payments(purchase_id);
create index supplier_payments_payment_date_idx on public.supplier_payments(payment_date);

-- opening_balance is a starting debt, not itself a "purchase" -- kept
-- separate from total_purchased and only folded into remaining_balance.
create or replace function public.supplier_balances()
returns table (
  supplier_id uuid,
  supplier_name text,
  total_purchased numeric,
  total_paid numeric,
  remaining_balance numeric
)
language sql
stable
set search_path = public
as $$
  select
    s.id,
    s.name,
    coalesce(p.total_purchased, 0) as total_purchased,
    coalesce(pay.total_paid, 0) as total_paid,
    s.opening_balance + coalesce(p.total_purchased, 0) - coalesce(pay.total_paid, 0) as remaining_balance
  from public.suppliers s
  left join (
    select supplier_id, sum(total_amount) as total_purchased
    from public.supplier_purchases
    where farm_id = current_farm_id()
    group by supplier_id
  ) p on p.supplier_id = s.id
  left join (
    select supplier_id, sum(amount) as total_paid
    from public.supplier_payments
    where farm_id = current_farm_id()
    group by supplier_id
  ) pay on pay.supplier_id = s.id
  where s.farm_id = current_farm_id();
$$;

revoke execute on function public.supplier_balances() from public;
revoke execute on function public.supplier_balances() from anon;
grant execute on function public.supplier_balances() to authenticated;

do $do$
declare
  t text;
  general_tables text[] := array['suppliers', 'supplier_purchases', 'supplier_payments'];
begin
  foreach t in array general_tables loop
    execute format('alter table public.%I enable row level security', t);
    execute format(
      'create policy %I on public.%I for select using (farm_id = current_farm_id())',
      t || '_select_farm', t
    );
    execute format(
      'create policy %I on public.%I for insert with check (farm_id = current_farm_id())',
      t || '_insert_farm', t
    );
    execute format(
      'create policy %I on public.%I for update using (farm_id = current_farm_id()) with check (farm_id = current_farm_id())',
      t || '_update_farm', t
    );
    execute format(
      'create policy %I on public.%I for delete using (farm_id = current_farm_id() and is_admin())',
      t || '_delete_admin', t
    );
  end loop;
end;
$do$;
