-- One-time bootstrap of the very first admin. Every later user is created
-- through the create-user Edge Function using the admin API; this direct
-- insert exists only because that function itself requires a caller who is
-- already an admin, and profiles started out empty. email/password:
-- admin@bmfarm.com / BmFarm@2026 (change after first login).
do $do$
declare
  new_user_id uuid := gen_random_uuid();
  farm_uuid uuid;
begin
  select id into farm_uuid from public.farms order by created_at limit 1;

  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password,
    email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
    created_at, updated_at, is_sso_user, is_anonymous,
    confirmation_token, recovery_token, email_change_token_new, email_change
  ) values (
    '00000000-0000-0000-0000-000000000000',
    new_user_id,
    'authenticated',
    'authenticated',
    'admin@bmfarm.com',
    extensions.crypt('BmFarm@2026', extensions.gen_salt('bf')),
    now(),
    jsonb_build_object('provider', 'email', 'providers', jsonb_build_array('email')),
    jsonb_build_object('full_name', 'ایڈمن', 'role', 'admin', 'farm_id', farm_uuid::text),
    now(), now(), false, false,
    -- GoTrue scans these into non-nullable Go strings; the column default
    -- of NULL breaks password sign-in with "converting NULL to string is
    -- unsupported", so they must be set explicitly to ''.
    '', '', '', ''
  );

  insert into auth.identities (
    id, provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at
  ) values (
    gen_random_uuid(), new_user_id::text, new_user_id,
    jsonb_build_object('sub', new_user_id::text, 'email', 'admin@bmfarm.com', 'email_verified', true),
    'email', now(), now(), now()
  );

  insert into public.user_credentials (user_id, farm_id, password)
  values (new_user_id, farm_uuid, 'BmFarm@2026');
end;
$do$;
