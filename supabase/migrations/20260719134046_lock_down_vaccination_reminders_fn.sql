-- generate_vaccination_reminders() is meant to run only via the pg_cron job
-- (which executes as the job owner), never as a REST-callable RPC. Supabase
-- auto-grants EXECUTE on new functions to anon/authenticated by default, so
-- these must be revoked explicitly.
revoke execute on function public.generate_vaccination_reminders() from public;
revoke execute on function public.generate_vaccination_reminders() from anon;
revoke execute on function public.generate_vaccination_reminders() from authenticated;
