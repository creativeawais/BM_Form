-- user_credentials is admin-only under RLS (it mirrors plaintext passwords
-- for the admin "view password" feature). A non-admin user changing their
-- OWN password via Supabase Auth has no RLS path to update their own mirror
-- row, so that admin view would go stale. This SECURITY DEFINER function
-- lets any authenticated user sync only their own row (auth.uid()), after
-- Auth.updateUser() has already changed the real password client-side.
create or replace function public.sync_own_password_credential(p_password text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_farm_id uuid;
begin
  select farm_id into v_farm_id from public.profiles where id = auth.uid();
  if v_farm_id is null then
    raise exception 'profile not found';
  end if;

  insert into public.user_credentials (user_id, farm_id, password)
  values (auth.uid(), v_farm_id, p_password)
  on conflict (user_id) do update set password = excluded.password, updated_at = now();
end;
$$;

revoke execute on function public.sync_own_password_credential(text) from public;
revoke execute on function public.sync_own_password_credential(text) from anon;
grant execute on function public.sync_own_password_credential(text) to authenticated;
