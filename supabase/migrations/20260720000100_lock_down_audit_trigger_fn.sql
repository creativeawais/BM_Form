-- audit_trigger_fn is a trigger function only -- it must never be callable
-- directly as an RPC (the security advisor flagged it as anon/authenticated
-- executable, since Postgres auto-exposes every public-schema function via
-- PostgREST unless revoked). Verified live that revoking EXECUTE does not
-- stop the trigger itself from firing on insert/update/delete.
revoke execute on function public.audit_trigger_fn() from public;
revoke execute on function public.audit_trigger_fn() from anon;
revoke execute on function public.audit_trigger_fn() from authenticated;
