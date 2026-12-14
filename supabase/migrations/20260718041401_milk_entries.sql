create table public.milk_entries (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  animal_id uuid not null references public.animals(id),
  entry_date date not null,
  morning_qty numeric(10,2) not null default 0 check (morning_qty >= 0),
  evening_qty numeric(10,2) not null default 0 check (evening_qty >= 0),
  afternoon_qty numeric(10,2) not null default 0 check (afternoon_qty >= 0),
  total_qty numeric(10,2) generated always as (morning_qty + evening_qty + afternoon_qty) stored,
  fat_percentage numeric(5,2),
  quality_note text,
  notes text,
  created_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (farm_id, animal_id, entry_date)
);

create index milk_entries_farm_id_idx on public.milk_entries(farm_id);
create index milk_entries_animal_id_idx on public.milk_entries(animal_id);
create index milk_entries_entry_date_idx on public.milk_entries(entry_date);

create trigger milk_entries_set_updated_at
  before update on public.milk_entries
  for each row execute function public.set_updated_at();
