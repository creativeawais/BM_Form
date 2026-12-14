-- Supabase grants execute on new public-schema functions to anon/authenticated
-- directly (in addition to PUBLIC), so revoking from PUBLIC alone was not
-- enough -- anon must be revoked explicitly too.
revoke execute on function public.current_farm_id() from anon;
revoke execute on function public.is_admin() from anon;
