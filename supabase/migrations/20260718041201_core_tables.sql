create table public.farms (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  owner_name text,
  phone text,
  address text,
  logo_url text,
  default_milk_price numeric(12,2),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger farms_set_updated_at
  before update on public.farms
  for each row execute function public.set_updated_at();

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  farm_id uuid not null references public.farms(id),
  full_name text,
  phone text,
  email text,
  role text not null default 'worker' check (role in ('admin','manager','worker')),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index profiles_farm_id_idx on public.profiles(farm_id);

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- Admin-visible copy of a user's admin-set password. Supabase Auth still
-- owns real authentication/hashing; this table exists only so an admin can
-- look up a forgotten password. It is a separate table (not a column on
-- profiles) because Postgres RLS is row-scoped, not column-scoped -- this
-- is the only way to make the password unreadable by the user it belongs to
-- while still being readable by an admin.
create table public.user_credentials (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  farm_id uuid not null references public.farms(id),
  password text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index user_credentials_farm_id_idx on public.user_credentials(farm_id);

create trigger user_credentials_set_updated_at
  before update on public.user_credentials
  for each row execute function public.set_updated_at();
