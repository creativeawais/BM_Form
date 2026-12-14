-- GoTrue scans confirmation_token/recovery_token/email_change_token_new/
-- email_change into non-nullable Go strings; the bootstrap insert left them
-- at their column default of NULL, which broke password sign-in with
-- "converting NULL to string is unsupported". Users created through the
-- Admin API (i.e. everyone after the bootstrap admin) don't hit this,
-- since GoTrue's own createUser code sets these to '' itself.
update auth.users
set
  confirmation_token = coalesce(confirmation_token, ''),
  recovery_token = coalesce(recovery_token, ''),
  email_change_token_new = coalesce(email_change_token_new, ''),
  email_change = coalesce(email_change, '')
where email = 'admin@bmfarm.com';
