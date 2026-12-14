insert into public.farms (name)
select 'بسم اللہ ملک فارم'
where not exists (select 1 from public.farms where name = 'بسم اللہ ملک فارم');

do $do$
declare
  fid uuid;
begin
  select id into fid from public.farms where name = 'بسم اللہ ملک فارم' limit 1;

  insert into public.expense_categories (farm_id, name_urdu, name_key, is_default)
  values
    (fid, 'چارہ', 'fodder', true),
    (fid, 'ونڈا', 'wanda', true),
    (fid, 'ادویات', 'medicine', true),
    (fid, 'ڈاکٹر فیس', 'doctor_fee', true),
    (fid, 'ویکسین', 'vaccine', true),
    (fid, 'بجلی', 'electricity', true),
    (fid, 'پانی', 'water', true),
    (fid, 'مزدوری', 'labor', true),
    (fid, 'ٹرانسپورٹ', 'transport', true),
    (fid, 'مرمت', 'repair', true),
    (fid, 'فارم کا سامان', 'farm_supplies', true),
    (fid, 'صفائی', 'cleaning', true),
    (fid, 'جانور کی خریداری', 'animal_purchase', true),
    (fid, 'دیگر اخراجات', 'other', true)
  on conflict (farm_id, name_key) do nothing;
end;
$do$;
