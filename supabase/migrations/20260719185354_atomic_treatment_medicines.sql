-- Phase 13 fix 0a: the old restore->delete->insert->deduct sequence ran as
-- 4+ separate client round trips -- a failure partway silently corrupted
-- medicine stock. This does the whole thing in one transaction: restore
-- stock for every existing row tied to the treatment, delete them, then
-- insert the new set and deduct stock for each. Pass an empty array to just
-- restore stock (used when deleting a treatment entirely).
create or replace function public.save_treatment_medicines(p_treatment_id uuid, p_rows jsonb)
returns void
language plpgsql
set search_path = public
as $$
declare
  old_row record;
  new_row jsonb;
  v_farm_id uuid;
begin
  select farm_id into v_farm_id from public.animal_treatments where id = p_treatment_id;
  if v_farm_id is null then
    raise exception 'treatment not found';
  end if;

  for old_row in
    select medicine_id, quantity_used from public.treatment_medicines where treatment_id = p_treatment_id
  loop
    update public.medicines set current_stock = current_stock + old_row.quantity_used
      where id = old_row.medicine_id;
  end loop;
  delete from public.treatment_medicines where treatment_id = p_treatment_id;

  for new_row in select * from jsonb_array_elements(coalesce(p_rows, '[]'::jsonb)) loop
    insert into public.treatment_medicines (farm_id, treatment_id, medicine_id, quantity_used, cost)
    values (
      v_farm_id,
      p_treatment_id,
      (new_row->>'medicine_id')::uuid,
      (new_row->>'quantity_used')::numeric,
      (new_row->>'cost')::numeric
    );
    update public.medicines
      set current_stock = current_stock - (new_row->>'quantity_used')::numeric
      where id = (new_row->>'medicine_id')::uuid;
  end loop;
end;
$$;

revoke execute on function public.save_treatment_medicines(uuid, jsonb) from public;
revoke execute on function public.save_treatment_medicines(uuid, jsonb) from anon;
grant execute on function public.save_treatment_medicines(uuid, jsonb) to authenticated;
