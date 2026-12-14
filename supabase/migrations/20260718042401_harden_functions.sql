-- Lock down search_path on trigger functions (prevents search_path hijacking).
alter function public.set_updated_at() set search_path = public;
alter function public.fill_treatment_medicine_farm_id() set search_path = public;

-- These are internal RLS helpers, not meant to be called directly over the
-- REST API by anon or authenticated clients.
revoke execute on function public.current_farm_id() from public;
revoke execute on function public.is_admin() from public;
grant execute on function public.current_farm_id() to authenticated;
grant execute on function public.is_admin() to authenticated;
