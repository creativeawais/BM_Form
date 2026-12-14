-- Reliability choice: a DB trigger on auth.users creates the profiles row,
-- rather than the create-user Edge Function inserting it explicitly. This
-- guarantees a profile always exists the instant an auth user exists (even
-- if the Edge Function's own insert step were interrupted afterward), which
-- matters because current_farm_id()/is_admin() -- and therefore every RLS
-- policy -- depend on that profiles row existing.
--
-- The Edge Function passes full_name/role/phone/farm_id via
-- auth.admin.createUser's user_metadata, which lands in raw_user_meta_data
-- here. user_credentials (which holds the plain password) is still inserted
-- explicitly by the Edge Function, since the trigger has no access to it.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  target_farm_id uuid;
begin
  target_farm_id := nullif(new.raw_user_meta_data->>'farm_id', '')::uuid;

  if target_farm_id is null then
    select id into target_farm_id from public.farms order by created_at limit 1;
  end if;

  insert into public.profiles (id, farm_id, full_name, phone, email, role, is_active)
  values (
    new.id,
    target_farm_id,
    coalesce(new.raw_user_meta_data->>'full_name', ''),
    new.raw_user_meta_data->>'phone',
    new.email,
    coalesce(new.raw_user_meta_data->>'role', 'worker'),
    true
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
