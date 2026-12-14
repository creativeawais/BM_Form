create table public.expense_categories (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  name_urdu text not null,
  name_key text not null,
  is_default boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (farm_id, name_key)
);

create index expense_categories_farm_id_idx on public.expense_categories(farm_id);

create table public.expenses (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  category_id uuid references public.expense_categories(id),
  title text not null,
  expense_date date not null,
  amount numeric(12,2) not null check (amount > 0),
  supplier text,
  payment_method text check (payment_method in ('cash','bank','easypaisa','jazzcash','other')),
  animal_id uuid references public.animals(id),
  quantity numeric(10,2),
  unit text,
  receipt_url text,
  notes text,
  created_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create index expenses_farm_id_idx on public.expenses(farm_id);
create index expenses_category_id_idx on public.expenses(category_id);
create index expenses_animal_id_idx on public.expenses(animal_id);
create index expenses_expense_date_idx on public.expenses(expense_date);

create trigger expenses_set_updated_at
  before update on public.expenses
  for each row execute function public.set_updated_at();
