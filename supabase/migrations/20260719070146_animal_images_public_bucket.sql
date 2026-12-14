-- Signed URLs expire (were stored with a 1-year TTL), which silently
-- breaks every animal photo eventually. Switch to storing just the storage
-- path and generating the display URL at read time instead.
alter table public.animals rename column image_url to image_path;

-- Defensive: if any row already holds a full signed/public URL from the
-- old approach, reduce it down to the bare "{farm_id}/{filename}" path.
update public.animals
set image_path = substring(image_path from 'animal-images/([^?]+)')
where image_path is not null and image_path ~ '^https?://';

-- Animal photos aren't sensitive -- a public bucket means the display URL
-- never expires and needs no signing. Uploads/updates/deletes stay
-- authenticated + farm-scoped; only READ becomes public.
update storage.buckets set public = true where id = 'animal-images';

drop policy if exists "animal-images_select" on storage.objects;

create policy "animal-images_public_select"
on storage.objects for select
using (bucket_id = 'animal-images');

-- Any farm member who can edit an animal should be able to change/remove
-- its photo too -- this brought insert/update/delete in line with the
-- animals table's own edit permission instead of requiring admin.
drop policy if exists "animal-images_update" on storage.objects;
drop policy if exists "animal-images_delete" on storage.objects;

create policy "animal-images_update"
on storage.objects for update
using (bucket_id = 'animal-images' and (storage.foldername(name))[1] = current_farm_id()::text)
with check (bucket_id = 'animal-images' and (storage.foldername(name))[1] = current_farm_id()::text);

create policy "animal-images_delete"
on storage.objects for delete
using (bucket_id = 'animal-images' and (storage.foldername(name))[1] = current_farm_id()::text);
