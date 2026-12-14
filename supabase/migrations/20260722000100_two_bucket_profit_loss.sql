-- Two-bucket accounting redesign (client fix round):
--   بکٹ 1 (دودھ کا منافع) = milk_income - feed_cost. This mirrors the
--     dashboard's daily P&L exactly, just summed over the report's range.
--   بکٹ 2 (دیگر اخراجات / overhead) = treatment + vaccination + salary +
--     general expenses. feed_cost is explicitly NOT part of overhead -- it
--     already belongs to bucket 1, so including it here would double count it.
--   خالص منافع = بکٹ1 - بکٹ2.
--   جانور کی خریداری = animals.purchase_price for animals bought in range.
--     This is a SEPARATE capital line, excluded from both overhead and net
--     profit -- it's a one-time investment, not an operating cost.
--
-- NO DOUBLE COUNTING: bulk supplier_purchases (feed bought in bulk) are
-- NEVER an expense anywhere in this RPC. They only become a cost when
-- actually fed to an animal, recorded in animal_daily_feed.total_cost.
-- Until then, an unconsumed bulk purchase is purely a supplier payable,
-- already tracked by supplier_balances() -- counting it here too would
-- double-count the same rupees twice (once as inventory spend, again when
-- consumed as feed_cost).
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
  general_cost as (
    select coalesce(sum(e.amount), 0) as amount
    from expenses e
    left join expense_categories ec on ec.id = e.category_id
    where e.farm_id = current_farm_id() and e.deleted_at is null
      and e.expense_date between p_from and p_to
      and coalesce(ec.name_key, '') not in ('fodder', 'wanda', 'medicine', 'vaccine', 'labor')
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
    'overhead_total', t.amount + v.amount + s.amount + g.amount,
    'net_profit', (i.milk_income - f.amount) - (t.amount + v.amount + s.amount + g.amount),
    'animal_purchase_total', ap.amount
  )
  from income i, feed_cost f, treatment_cost t, vaccination_cost v, salary_cost s, general_cost g, animal_purchases ap;
$$;

revoke execute on function public.report_profit_loss(date, date) from public;
revoke execute on function public.report_profit_loss(date, date) from anon;
grant execute on function public.report_profit_loss(date, date) to authenticated;
