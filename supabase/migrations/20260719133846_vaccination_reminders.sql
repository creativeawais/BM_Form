create extension if not exists pg_cron with schema extensions;

alter table public.notifications add column scheduled_for timestamptz;

-- Prevents the daily job from inserting the exact same reminder twice.
alter table public.notifications
  add constraint notifications_reminder_unique
  unique (farm_id, type, related_table, related_id, scheduled_for);

-- Runs across ALL farms (there's no authenticated caller when pg_cron fires
-- this), so it can't rely on current_farm_id() -- it reads farm_id straight
-- off each vaccination row instead. SECURITY DEFINER so it can insert
-- regardless of RLS; not granted to anon/authenticated, only ever meant to
-- be invoked by the cron job (which runs as the job owner).
create or replace function public.generate_vaccination_reminders()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.notifications (farm_id, type, title_urdu, body_urdu, related_table, related_id, scheduled_for)
  select
    v.farm_id,
    'vaccination_reminder',
    'ویکسینیشن یاد دہانی',
    coalesce(a.name, a.tag_number) || ' (ٹیگ ' || a.tag_number || ') کی ویکسینیشن 7 دن میں مقررہ ہے۔',
    'vaccinations',
    v.id,
    (v.next_vaccination_date - 7)::timestamptz
  from public.vaccinations v
  join public.animals a on a.id = v.animal_id
  where v.next_vaccination_date is not null
    and v.next_vaccination_date > current_date
  on conflict (farm_id, type, related_table, related_id, scheduled_for) do nothing;

  insert into public.notifications (farm_id, type, title_urdu, body_urdu, related_table, related_id, scheduled_for)
  select
    v.farm_id,
    'vaccination_due',
    'ویکسینیشن کا دن',
    coalesce(a.name, a.tag_number) || ' (ٹیگ ' || a.tag_number || ') کی ویکسینیشن آج مقررہ ہے۔',
    'vaccinations',
    v.id,
    v.next_vaccination_date::timestamptz
  from public.vaccinations v
  join public.animals a on a.id = v.animal_id
  where v.next_vaccination_date is not null
    and v.next_vaccination_date > current_date
  on conflict (farm_id, type, related_table, related_id, scheduled_for) do nothing;
end;
$$;

select cron.schedule(
  'generate-vaccination-reminders',
  '0 6 * * *',
  $$select public.generate_vaccination_reminders();$$
);
