create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  user_id uuid references auth.users(id) on delete cascade,
  type text,
  title_urdu text,
  body_urdu text,
  related_table text,
  related_id uuid,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index notifications_farm_id_idx on public.notifications(farm_id);

create table public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  table_name text not null,
  record_id uuid,
  action text not null,
  old_values jsonb,
  new_values jsonb,
  performed_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now()
);

create index audit_logs_farm_id_idx on public.audit_logs(farm_id);

create table public.app_settings (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  key text not null,
  value text,
  updated_at timestamptz not null default now(),
  unique (farm_id, key)
);

create index app_settings_farm_id_idx on public.app_settings(farm_id);

create trigger app_settings_set_updated_at
  before update on public.app_settings
  for each row execute function public.set_updated_at();
