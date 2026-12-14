create table public.animals (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  tag_number text not null,
  name text,
  image_url text,
  animal_type text,
  breed text,
  gender text,
  date_of_birth date,
  purchase_date date,
  purchase_price numeric(12,2),
  source_seller text,
  color text,
  weight numeric(10,2),
  status text not null default 'milking'
    check (status in ('milking','dry','pregnant','sick','under_treatment','sold','dead')),
  is_milking boolean not null default false,
  is_pregnant boolean not null default false,
  health_status text not null default 'healthy'
    check (health_status in ('healthy','sick','under_treatment','recovered')),
  notes text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  created_by uuid references auth.users(id) on delete set null default auth.uid(),
  deleted_at timestamptz
);

create unique index animals_farm_tag_unique on public.animals(farm_id, tag_number) where deleted_at is null;
create index animals_farm_id_idx on public.animals(farm_id);

create trigger animals_set_updated_at
  before update on public.animals
  for each row execute function public.set_updated_at();
