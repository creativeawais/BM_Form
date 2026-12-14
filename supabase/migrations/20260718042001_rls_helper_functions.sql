-- Helper functions used by RLS policies. SECURITY DEFINER + owned by the
-- migration role (postgres), which bypasses RLS on profiles, so these can
-- safely query profiles from inside a policy on profiles without recursion.
create or replace function public.current_farm_id()
returns uuid
language sql
security definer
stable
set search_path = public
as $$
  select farm_id from public.profiles where id = auth.uid();
$$;

create or replace function public.is_admin()
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1 from public.profiles where id = auth.uid() and role = 'admin'
  );
$$;

grant execute on function public.current_farm_id() to authenticated;
grant execute on function public.is_admin() to authenticated;
