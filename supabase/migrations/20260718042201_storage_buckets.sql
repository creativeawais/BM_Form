insert into storage.buckets (id, name, public)
values
  ('animal-images', 'animal-images', false),
  ('receipts', 'receipts', false),
  ('prescriptions', 'prescriptions', false),
  ('farm-logo', 'farm-logo', false)
on conflict (id) do nothing;

-- Files are expected to be uploaded under a path prefixed with the farm id,
-- e.g. "{farm_id}/animal-123.jpg", so access can be scoped per farm.
do $do$
declare
  b text;
  buckets text[] := array['animal-images','receipts','prescriptions','farm-logo'];
begin
  foreach b in array buckets loop
    execute format(
      $f$create policy %I on storage.objects for select using (bucket_id = %L and (storage.foldername(name))[1] = public.current_farm_id()::text)$f$,
      b || '_select', b
    );
    execute format(
      $f$create policy %I on storage.objects for insert with check (bucket_id = %L and (storage.foldername(name))[1] = public.current_farm_id()::text)$f$,
      b || '_insert', b
    );
    execute format(
      $f$create policy %I on storage.objects for update using (bucket_id = %L and (storage.foldername(name))[1] = public.current_farm_id()::text and public.is_admin()) with check (bucket_id = %L and (storage.foldername(name))[1] = public.current_farm_id()::text)$f$,
      b || '_update', b, b
    );
    execute format(
      $f$create policy %I on storage.objects for delete using (bucket_id = %L and (storage.foldername(name))[1] = public.current_farm_id()::text and public.is_admin())$f$,
      b || '_delete', b
    );
  end loop;
end;
$do$;
