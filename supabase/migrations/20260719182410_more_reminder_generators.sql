-- Phase 12: medicine stock/expiry + treatment dose/followup reminders,
-- following generate_vaccination_reminders()'s exact idempotent pattern
-- (unique on farm_id+type+related_table+related_id+scheduled_for). All are
-- SECURITY DEFINER, cron-only (no grants to authenticated/anon).

create or replace function public.generate_medicine_stock_reminders()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.notifications (farm_id, type, title_urdu, body_urdu, related_table, related_id, scheduled_for)
  select
    m.farm_id,
    'medicine_low_stock',
    'دوا کا اسٹاک کم ہے',
    m.name || ' کا اسٹاک کم ہو گیا ہے (موجودہ: ' || m.current_stock || ' ' || m.unit || ')۔',
    'medicines',
    m.id,
    now()::date::timestamptz
  from public.medicines m
  where m.is_active and m.current_stock <= m.min_stock_level
  on conflict (farm_id, type, related_table, related_id, scheduled_for) do nothing;
end;
$$;

revoke execute on function public.generate_medicine_stock_reminders() from public;
revoke execute on function public.generate_medicine_stock_reminders() from anon;
revoke execute on function public.generate_medicine_stock_reminders() from authenticated;

create or replace function public.generate_medicine_expiry_reminders()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.notifications (farm_id, type, title_urdu, body_urdu, related_table, related_id, scheduled_for)
  select
    m.farm_id,
    case when m.expiry_date < current_date then 'medicine_expired' else 'medicine_expiring' end,
    case when m.expiry_date < current_date then 'دوا کی میعاد ختم' else 'دوا کی میعاد قریب ہے' end,
    m.name || (case when m.expiry_date < current_date then ' کی میعاد ختم ہو چکی ہے۔' else ' کی میعاد جلد ختم ہونے والی ہے۔' end),
    'medicines',
    m.id,
    now()::date::timestamptz
  from public.medicines m
  where m.is_active and m.expiry_date is not null and m.expiry_date <= current_date + 30
  on conflict (farm_id, type, related_table, related_id, scheduled_for) do nothing;
end;
$$;

revoke execute on function public.generate_medicine_expiry_reminders() from public;
revoke execute on function public.generate_medicine_expiry_reminders() from anon;
revoke execute on function public.generate_medicine_expiry_reminders() from authenticated;

create or replace function public.generate_treatment_dose_reminders()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.notifications (farm_id, type, title_urdu, body_urdu, related_table, related_id, scheduled_for)
  select
    t.farm_id,
    'treatment_next_dose',
    'علاج کی اگلی خوراک',
    coalesce(a.name, a.tag_number) || ' (ٹیگ ' || a.tag_number || ') کی اگلی خوراک کل مقررہ ہے۔',
    'animal_treatments',
    t.id,
    (t.next_dose_date - 1)::timestamptz
  from public.animal_treatments t
  join public.animals a on a.id = t.animal_id
  where t.next_dose_date = current_date + 1
  on conflict (farm_id, type, related_table, related_id, scheduled_for) do nothing;

  insert into public.notifications (farm_id, type, title_urdu, body_urdu, related_table, related_id, scheduled_for)
  select
    t.farm_id,
    'treatment_next_dose',
    'علاج کی اگلی خوراک',
    coalesce(a.name, a.tag_number) || ' (ٹیگ ' || a.tag_number || ') کی اگلی خوراک آج مقررہ ہے۔',
    'animal_treatments',
    t.id,
    t.next_dose_date::timestamptz
  from public.animal_treatments t
  join public.animals a on a.id = t.animal_id
  where t.next_dose_date = current_date
  on conflict (farm_id, type, related_table, related_id, scheduled_for) do nothing;
end;
$$;

revoke execute on function public.generate_treatment_dose_reminders() from public;
revoke execute on function public.generate_treatment_dose_reminders() from anon;
revoke execute on function public.generate_treatment_dose_reminders() from authenticated;

create or replace function public.generate_followup_reminders()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.notifications (farm_id, type, title_urdu, body_urdu, related_table, related_id, scheduled_for)
  select
    t.farm_id,
    'treatment_followup',
    'دوبارہ چیک اپ',
    coalesce(a.name, a.tag_number) || ' (ٹیگ ' || a.tag_number || ') کا دوبارہ چیک اپ آج مقررہ ہے۔',
    'animal_treatments',
    t.id,
    t.followup_date::timestamptz
  from public.animal_treatments t
  join public.animals a on a.id = t.animal_id
  where t.followup_date = current_date
  on conflict (farm_id, type, related_table, related_id, scheduled_for) do nothing;
end;
$$;

revoke execute on function public.generate_followup_reminders() from public;
revoke execute on function public.generate_followup_reminders() from anon;
revoke execute on function public.generate_followup_reminders() from authenticated;

-- Single wrapper so pg_cron only needs one job (renamed from the
-- vaccination-only job).
create or replace function public.generate_all_reminders()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  perform public.generate_vaccination_reminders();
  perform public.generate_medicine_stock_reminders();
  perform public.generate_medicine_expiry_reminders();
  perform public.generate_treatment_dose_reminders();
  perform public.generate_followup_reminders();
end;
$$;

revoke execute on function public.generate_all_reminders() from public;
revoke execute on function public.generate_all_reminders() from anon;
revoke execute on function public.generate_all_reminders() from authenticated;

select cron.unschedule('generate-vaccination-reminders');
select cron.schedule(
  'generate-all-reminders',
  '0 6 * * *',
  $$select public.generate_all_reminders();$$
);
