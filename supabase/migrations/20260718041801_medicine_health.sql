create table public.medicines (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  name text not null,
  medicine_type text,
  manufacturer text,
  unit text,
  current_stock numeric(10,2) not null default 0,
  min_stock_level numeric(10,2),
  purchase_price numeric(12,2),
  expiry_date date,
  supplier text,
  instructions text,
  notes text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index medicines_farm_id_idx on public.medicines(farm_id);

create trigger medicines_set_updated_at
  before update on public.medicines
  for each row execute function public.set_updated_at();

create table public.animal_treatments (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  animal_id uuid not null references public.animals(id),
  treatment_date date not null,
  problem text,
  symptoms text,
  diagnosis text,
  doctor_name text,
  treatment_details text,
  dose text,
  treatment_cost numeric(12,2) not null default 0,
  doctor_fee numeric(12,2) not null default 0,
  next_dose_date date,
  followup_date date,
  recovery_status text not null default 'ongoing'
    check (recovery_status in ('ongoing','improving','recovered','needs_recheck','critical')),
  attachment_url text,
  notes text,
  created_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index animal_treatments_farm_id_idx on public.animal_treatments(farm_id);
create index animal_treatments_animal_id_idx on public.animal_treatments(animal_id);
create index animal_treatments_treatment_date_idx on public.animal_treatments(treatment_date);

create trigger animal_treatments_set_updated_at
  before update on public.animal_treatments
  for each row execute function public.set_updated_at();

-- farm_id is not in the original spec's column list for this table, but is
-- added (and auto-filled from the parent treatment) to honor the "farm_id on
-- every table" rule -- the app never needs to set it itself.
create table public.treatment_medicines (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  treatment_id uuid not null references public.animal_treatments(id) on delete cascade,
  medicine_id uuid not null references public.medicines(id),
  quantity_used numeric(10,2) not null check (quantity_used > 0),
  cost numeric(12,2) default 0
);

create index treatment_medicines_farm_id_idx on public.treatment_medicines(farm_id);
create index treatment_medicines_treatment_id_idx on public.treatment_medicines(treatment_id);
create index treatment_medicines_medicine_id_idx on public.treatment_medicines(medicine_id);

create or replace function public.fill_treatment_medicine_farm_id()
returns trigger
language plpgsql
as $$
begin
  if new.farm_id is null then
    select farm_id into new.farm_id from public.animal_treatments where id = new.treatment_id;
  end if;
  return new;
end;
$$;

create trigger treatment_medicines_fill_farm_id
  before insert on public.treatment_medicines
  for each row execute function public.fill_treatment_medicine_farm_id();

create table public.vaccinations (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  animal_id uuid not null references public.animals(id),
  vaccine_name text not null,
  vaccination_date date not null,
  next_vaccination_date date,
  dose text,
  doctor_name text,
  cost numeric(12,2) not null default 0,
  notes text,
  created_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now(),
  check (next_vaccination_date is null or next_vaccination_date > vaccination_date)
);

create index vaccinations_farm_id_idx on public.vaccinations(farm_id);
create index vaccinations_animal_id_idx on public.vaccinations(animal_id);
create index vaccinations_vaccination_date_idx on public.vaccinations(vaccination_date);
