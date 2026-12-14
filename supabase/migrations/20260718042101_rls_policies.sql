-- farms: the row's own id is the farm identifier
alter table public.farms enable row level security;

create policy farms_select on public.farms
  for select using (id = public.current_farm_id());

create policy farms_insert_admin on public.farms
  for insert with check (public.is_admin());

create policy farms_update on public.farms
  for update using (id = public.current_farm_id()) with check (id = public.current_farm_id());

create policy farms_delete_admin on public.farms
  for delete using (id = public.current_farm_id() and public.is_admin());

-- profiles: self can read own row, admin can manage all rows in their farm
alter table public.profiles enable row level security;

create policy profiles_select_self on public.profiles
  for select using (id = auth.uid());

create policy profiles_select_admin on public.profiles
  for select using (public.is_admin() and farm_id = public.current_farm_id());

create policy profiles_insert_admin on public.profiles
  for insert with check (public.is_admin() and farm_id = public.current_farm_id());

create policy profiles_update_admin on public.profiles
  for update using (public.is_admin() and farm_id = public.current_farm_id())
  with check (public.is_admin() and farm_id = public.current_farm_id());

create policy profiles_delete_admin on public.profiles
  for delete using (public.is_admin() and farm_id = public.current_farm_id());

-- user_credentials: admin only, no self-access at all
alter table public.user_credentials enable row level security;

create policy user_credentials_admin_all on public.user_credentials
  for all using (public.is_admin() and farm_id = public.current_farm_id())
  with check (public.is_admin() and farm_id = public.current_farm_id());

-- audit_logs: any farm member can insert, only admin can read, nobody updates/deletes
alter table public.audit_logs enable row level security;

create policy audit_logs_insert_farm on public.audit_logs
  for insert with check (farm_id = public.current_farm_id());

create policy audit_logs_select_admin on public.audit_logs
  for select using (public.is_admin() and farm_id = public.current_farm_id());

-- Generic farm-scoped policy for all remaining farm tables:
-- SELECT/INSERT/UPDATE when farm_id matches caller's farm, DELETE admin only.
do $do$
declare
  t text;
  general_tables text[] := array[
    'animals','milk_entries','customers','milk_sales','customer_payments',
    'expense_categories','expenses','feed_items','feed_purchases','feed_usage',
    'medicines','animal_treatments','treatment_medicines','vaccinations',
    'notifications','app_settings'
  ];
begin
  foreach t in array general_tables loop
    execute format('alter table public.%I enable row level security', t);
    execute format(
      'create policy %I on public.%I for select using (farm_id = public.current_farm_id())',
      t || '_select_farm', t
    );
    execute format(
      'create policy %I on public.%I for insert with check (farm_id = public.current_farm_id())',
      t || '_insert_farm', t
    );
    execute format(
      'create policy %I on public.%I for update using (farm_id = public.current_farm_id()) with check (farm_id = public.current_farm_id())',
      t || '_update_farm', t
    );
    execute format(
      'create policy %I on public.%I for delete using (farm_id = public.current_farm_id() and public.is_admin())',
      t || '_delete_admin', t
    );
  end loop;
end;
$do$;
