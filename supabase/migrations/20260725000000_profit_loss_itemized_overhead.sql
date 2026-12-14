-- Client fix round: P&L screen must itemise دیگر اخراجات (overhead) instead
-- of a single lump sum. treatment_cost/vaccination_cost/salary_cost stay as
-- their own dedicated-table-sourced buckets (unchanged). The old single
-- general_cost lump is now backed by a per-category breakdown of the
-- expenses table, returned as 'overhead_categories' (jsonb array of
-- {name_key, name_urdu, amount}), while 'general_cost' remains the sum of
-- those categories for overhead_total math (no behavior change there).
--
-- Exclusions, same intent as before plus one addition:
--   fodder, wanda   -- feed, already counted in bucket 1 (feed_cost)
--   labor, vaccine  -- unchanged pre-existing exclusion (salary_cost /
--                      vaccination_cost already source these from their own
--                      dedicated tables, not the expenses table)
--   animal_purchase -- NEW exclusion. Was NOT excluded before, which meant
--                      a manual expense logged under this category double
--                      counted against the dedicated جانور کی خریداری
--                      capital line (animals.purchase_price). Capital
--                      purchases belong only in that separate line.
-- 'medicine' is now INCLUDED as its own itemised "ادویات" line (general
-- medicine stock purchases) -- distinct from treatment_medicines cost
-- (medicine used during a specific vet visit), which stays inside
-- treatment_cost as before. No overlap between the two sources.
create or replace function public.report_profit_loss(p_from date, p_to date)
returns jsonb
language sql
stable
set search_path = public
as $$
  with income as (
    select coalesce(sum(total_amount), 0) as milk_income
    from milk_sales where farm_id = current_farm_id() and sale_date between p_from and p_to
  ),
  feed_cost as (
    select coalesce(sum(total_cost), 0) as amount
    from animal_daily_feed where farm_id = current_farm_id() and feed_date between p_from and p_to
  ),
  treatment_cost as (
    select
      coalesce((
        select sum(coalesce(treatment_cost, 0) + coalesce(doctor_fee, 0)) from animal_treatments
        where farm_id = current_farm_id() and treatment_date between p_from and p_to
      ), 0)
      + coalesce((
        select sum(tm.cost) from treatment_medicines tm
        join animal_treatments t on t.id = tm.treatment_id
        where t.farm_id = current_farm_id() and t.treatment_date between p_from and p_to
      ), 0) as amount
  ),
  vaccination_cost as (
    select coalesce(sum(cost), 0) as amount
    from vaccinations where farm_id = current_farm_id() and vaccination_date between p_from and p_to
  ),
  salary_cost as (
    select coalesce(sum(amount), 0) as amount
    from worker_payments
    where farm_id = current_farm_id() and payment_date between p_from and p_to
      and payment_type in ('salary', 'advance', 'bonus')
  ),
  overhead_categories as (
    select
      coalesce(ec.name_key, 'other') as name_key,
      coalesce(ec.name_urdu, 'دیگر اخراجات') as name_urdu,
      sum(e.amount) as amount
    from expenses e
    left join expense_categories ec on ec.id = e.category_id
    where e.farm_id = current_farm_id() and e.deleted_at is null
      and e.expense_date between p_from and p_to
      and coalesce(ec.name_key, '') not in ('fodder', 'wanda', 'labor', 'vaccine', 'animal_purchase')
    group by 1, 2
  ),
  general_cost as (
    select coalesce(sum(amount), 0) as amount from overhead_categories
  ),
  animal_purchases as (
    select coalesce(sum(purchase_price), 0) as amount
    from animals
    where farm_id = current_farm_id() and purchase_date between p_from and p_to
      and deleted_at is null
  )
  select jsonb_build_object(
    'milk_income', i.milk_income,
    'feed_cost', f.amount,
    'milk_profit', i.milk_income - f.amount,
    'treatment_cost', t.amount,
    'vaccination_cost', v.amount,
    'salary_cost', s.amount,
    'general_cost', g.amount,
    'overhead_categories', coalesce(
      (select jsonb_agg(jsonb_build_object('name_key', oc.name_key, 'name_urdu', oc.name_urdu, 'amount', oc.amount) order by oc.amount desc)
       from overhead_categories oc),
      '[]'::jsonb
    ),
    'overhead_total', t.amount + v.amount + s.amount + g.amount,
    'net_profit', (i.milk_income - f.amount) - (t.amount + v.amount + s.amount + g.amount),
    'animal_purchase_total', ap.amount
  )
  from income i, feed_cost f, treatment_cost t, vaccination_cost v, salary_cost s, general_cost g, animal_purchases ap;
$$;

revoke execute on function public.report_profit_loss(date, date) from public;
revoke execute on function public.report_profit_loss(date, date) from anon;
grant execute on function public.report_profit_loss(date, date) to authenticated;
