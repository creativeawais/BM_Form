-- Phase 13 section 7: audit_logs existed but nothing wrote to it. A
-- SECURITY DEFINER trigger is used so it can write regardless of the
-- calling user's own row-level permissions. (RLS + an admin-only SELECT
-- policy and a farm-scoped INSERT policy on audit_logs already existed from
-- an earlier phase -- this migration only adds the trigger function and
-- attaches it to the financially significant tables.)
create or replace function public.audit_trigger_fn()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_farm_id uuid;
  v_old jsonb;
  v_new jsonb;
begin
  if tg_op = 'DELETE' then
    v_farm_id := old.farm_id;
    v_old := to_jsonb(old);
    v_new := null;
  elsif tg_op = 'INSERT' then
    v_farm_id := new.farm_id;
    v_old := null;
    v_new := to_jsonb(new);
  else
    v_farm_id := new.farm_id;
    v_old := to_jsonb(old);
    v_new := to_jsonb(new);
  end if;

  insert into public.audit_logs (farm_id, table_name, record_id, action, old_values, new_values, performed_by)
  values (
    v_farm_id,
    tg_table_name,
    coalesce((v_new->>'id')::uuid, (v_old->>'id')::uuid),
    lower(tg_op),
    v_old,
    v_new,
    auth.uid()
  );

  if tg_op = 'DELETE' then
    return old;
  else
    return new;
  end if;
end;
$$;

do $do$
declare
  t text;
  audited_tables text[] := array[
    'animals', 'milk_entries', 'milk_sales', 'customer_payments', 'expenses',
    'supplier_purchases', 'supplier_payments', 'worker_payments',
    'animal_treatments', 'medicines'
  ];
begin
  foreach t in array audited_tables loop
    execute format('drop trigger if exists %I on public.%I', t || '_audit_trigger', t);
    execute format(
      'create trigger %I after insert or update or delete on public.%I for each row execute function public.audit_trigger_fn()',
      t || '_audit_trigger', t
    );
  end loop;
end;
$do$;
