-- Phase 13: reporting RPCs. All SECURITY INVOKER (default), scoped via
-- current_farm_id(), revoked from anon/public, granted to authenticated.
-- Compound reports (summary + breakdowns + series) return a single jsonb
-- object so the app gets everything in one round trip; ledgers and rankings
-- return TABLE since they're naturally one-row-per-record.

create or replace function public.report_milk_production(p_from date, p_to date)
returns jsonb
language sql
stable
set search_path = public
as $$
  select jsonb_build_object(
    'total_milk', coalesce(sum(total_qty), 0),
    'morning_total', coalesce(sum(morning_qty), 0),
    'evening_total', coalesce(sum(evening_qty), 0),
    'afternoon_total', coalesce(sum(afternoon_qty), 0),
    'daily_average', case when count(distinct entry_date) > 0
      then coalesce(sum(total_qty), 0) / count(distinct entry_date) else 0 end,
    'highest_animal', (
      select jsonb_build_object('animal_id', s.animal_id, 'tag_number', a.tag_number, 'name', a.name, 'total', s.total)
      from (
        select animal_id, sum(total_qty) as total from milk_entries
        where farm_id = current_farm_id() and entry_date between p_from and p_to
        group by animal_id order by total desc limit 1
      ) s
      join animals a on a.id = s.animal_id
    ),
    'lowest_animal', (
      select jsonb_build_object('animal_id', s.animal_id, 'tag_number', a.tag_number, 'name', a.name, 'total', s.total)
      from (
        select animal_id, sum(total_qty) as total from milk_entries
        where farm_id = current_farm_id() and entry_date between p_from and p_to
        group by animal_id order by total asc limit 1
      ) s
      join animals a on a.id = s.animal_id
    ),
    'date_series', (
      select coalesce(jsonb_agg(jsonb_build_object('date', entry_date, 'total', total) order by entry_date), '[]'::jsonb)
      from (
        select entry_date, sum(total_qty) as total from milk_entries
        where farm_id = current_farm_id() and entry_date between p_from and p_to
        group by entry_date
      ) x
    ),
    'animal_series', (
      select coalesce(jsonb_agg(jsonb_build_object('animal_id', animal_id, 'tag_number', tag_number, 'name', name, 'total', total) order by total desc), '[]'::jsonb)
      from (
        select m.animal_id, a.tag_number, a.name, sum(m.total_qty) as total
        from milk_entries m join animals a on a.id = m.animal_id
        where m.farm_id = current_farm_id() and m.entry_date between p_from and p_to
        group by m.animal_id, a.tag_number, a.name
      ) y
    )
  )
  from milk_entries
  where farm_id = current_farm_id() and entry_date between p_from and p_to;
$$;

revoke execute on function public.report_milk_production(date, date) from public;
revoke execute on function public.report_milk_production(date, date) from anon;
grant execute on function public.report_milk_production(date, date) to authenticated;

create or replace function public.report_milk_sales(p_from date, p_to date)
returns jsonb
language sql
stable
set search_path = public
as $$
  select jsonb_build_object(
    'total_litres', coalesce(sum(quantity), 0),
    'gross_amount', coalesce(sum(total_amount), 0),
    'received_amount', coalesce(sum(received_amount), 0),
    'outstanding', coalesce(sum(total_amount - received_amount), 0),
    'avg_price_per_litre', case when coalesce(sum(quantity), 0) > 0
      then sum(total_amount) / sum(quantity) else 0 end,
    'customer_series', (
      select coalesce(jsonb_agg(jsonb_build_object('customer_id', customer_id, 'name', name, 'litres', litres, 'amount', amount) order by amount desc), '[]'::jsonb)
      from (
        select s.customer_id, c.name, sum(s.quantity) as litres, sum(s.total_amount) as amount
        from milk_sales s join customers c on c.id = s.customer_id
        where s.farm_id = current_farm_id() and s.sale_date between p_from and p_to
        group by s.customer_id, c.name
      ) x
    ),
    'date_series', (
      select coalesce(jsonb_agg(jsonb_build_object('date', sale_date, 'litres', litres, 'amount', amount) order by sale_date), '[]'::jsonb)
      from (
        select sale_date, sum(quantity) as litres, sum(total_amount) as amount from milk_sales
        where farm_id = current_farm_id() and sale_date between p_from and p_to
        group by sale_date
      ) y
    )
  )
  from milk_sales
  where farm_id = current_farm_id() and sale_date between p_from and p_to;
$$;

revoke execute on function public.report_milk_sales(date, date) from public;
revoke execute on function public.report_milk_sales(date, date) from anon;
grant execute on function public.report_milk_sales(date, date) to authenticated;

create or replace function public.report_expenses(p_from date, p_to date)
returns jsonb
language sql
stable
set search_path = public
as $$
  select jsonb_build_object(
    'total', coalesce(sum(amount), 0),
    'category_series', (
      select coalesce(jsonb_agg(jsonb_build_object('category_id', category_id, 'name', name, 'amount', amount) order by amount desc), '[]'::jsonb)
      from (
        select e.category_id, ec.name_urdu as name, sum(e.amount) as amount
        from expenses e join expense_categories ec on ec.id = e.category_id
        where e.farm_id = current_farm_id() and e.deleted_at is null and e.expense_date between p_from and p_to
        group by e.category_id, ec.name_urdu
      ) x
    ),
    'animal_series', (
      select coalesce(jsonb_agg(jsonb_build_object('animal_id', animal_id, 'tag_number', tag_number, 'name', name, 'amount', amount) order by amount desc), '[]'::jsonb)
      from (
        select e.animal_id, a.tag_number, a.name, sum(e.amount) as amount
        from expenses e join animals a on a.id = e.animal_id
        where e.farm_id = current_farm_id() and e.deleted_at is null and e.animal_id is not null
          and e.expense_date between p_from and p_to
        group by e.animal_id, a.tag_number, a.name
      ) y
    ),
    'date_series', (
      select coalesce(jsonb_agg(jsonb_build_object('date', expense_date, 'amount', amount) order by expense_date), '[]'::jsonb)
      from (
        select expense_date, sum(amount) as amount from expenses
        where farm_id = current_farm_id() and deleted_at is null and expense_date between p_from and p_to
        group by expense_date
      ) z
    )
  )
  from expenses
  where farm_id = current_farm_id() and deleted_at is null and expense_date between p_from and p_to;
$$;

revoke execute on function public.report_expenses(date, date) from public;
revoke execute on function public.report_expenses(date, date) from anon;
grant execute on function public.report_expenses(date, date) to authenticated;

-- Cost source ownership (so nothing is double-counted):
--   feed        = animal_daily_feed.total_cost only
--   treatment   = animal_treatments.(treatment_cost + doctor_fee) + treatment_medicines.cost
--   vaccination = vaccinations.cost only
--   salary      = worker_payments.amount where payment_type in ('salary','advance','bonus') --
--                 'deduction' is excluded: it's an accounting adjustment to what's owed, not a
--                 cash outflow (worker_balances() already excludes it from remaining_payable too).
--   general     = expenses.amount, EXCLUDING rows whose category is one the other four sources
--                 already own (name_key in 'fodder','wanda','medicine','vaccine','labor') -- those
--                 categories exist so old/manual entries can still be categorized, but the
--                 authoritative record for feed/treatment/vaccination/salary is its own module,
--                 not a duplicate general-expense row.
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
  )
  select jsonb_build_object(
    'gross_income', i.milk_income,
    'feed_cost', f.amount,
    'treatment_cost', t.amount,
    'vaccination_cost', v.amount,
    'salary_cost', s.amount,
    'general_cost', g.amount,
    'total_expenses', f.amount + t.amount + v.amount + s.amount + g.amount,
    'net_profit', i.milk_income - (f.amount + t.amount + v.amount + s.amount + g.amount)
  )
  from income i, feed_cost f, treatment_cost t, vaccination_cost v, salary_cost s, general_cost g;
$$;

revoke execute on function public.report_profit_loss(date, date) from public;
revoke execute on function public.report_profit_loss(date, date) from anon;
grant execute on function public.report_profit_loss(date, date) to authenticated;

create or replace function public.report_customer_ledger(p_customer_id uuid, p_from date, p_to date)
returns table (entry_date date, entry_type text, description text, amount numeric, running_balance numeric)
language sql
stable
set search_path = public
as $$
  with opening as (
    select
      coalesce((select opening_balance from customers where id = p_customer_id and farm_id = current_farm_id()), 0)
      + coalesce((select sum(total_amount) from milk_sales where customer_id = p_customer_id and farm_id = current_farm_id() and sale_date < p_from), 0)
      - coalesce((select sum(amount) from customer_payments where customer_id = p_customer_id and farm_id = current_farm_id() and payment_date < p_from), 0)
      as balance
  ),
  entries as (
    select sale_date as d, 'sale'::text as entry_type, 'دودھ کی فروخت'::text as description, total_amount as amount
    from milk_sales where customer_id = p_customer_id and farm_id = current_farm_id() and sale_date between p_from and p_to
    union all
    select payment_date, 'payment', 'ادائیگی', -amount
    from customer_payments where customer_id = p_customer_id and farm_id = current_farm_id() and payment_date between p_from and p_to
  )
  select
    e.d, e.entry_type, e.description, e.amount,
    o.balance + sum(e.amount) over (order by e.d, e.entry_type rows between unbounded preceding and current row)
  from entries e, opening o
  order by e.d, e.entry_type;
$$;

revoke execute on function public.report_customer_ledger(uuid, date, date) from public;
revoke execute on function public.report_customer_ledger(uuid, date, date) from anon;
grant execute on function public.report_customer_ledger(uuid, date, date) to authenticated;

create or replace function public.report_supplier_ledger(p_supplier_id uuid, p_from date, p_to date)
returns table (entry_date date, entry_type text, description text, amount numeric, running_balance numeric)
language sql
stable
set search_path = public
as $$
  with opening as (
    select
      coalesce((select opening_balance from suppliers where id = p_supplier_id and farm_id = current_farm_id()), 0)
      + coalesce((select sum(total_amount) from supplier_purchases where supplier_id = p_supplier_id and farm_id = current_farm_id() and purchase_date < p_from), 0)
      - coalesce((select sum(amount) from supplier_payments where supplier_id = p_supplier_id and farm_id = current_farm_id() and payment_date < p_from), 0)
      as balance
  ),
  entries as (
    select purchase_date as d, 'purchase'::text as entry_type, item_name as description, total_amount as amount
    from supplier_purchases where supplier_id = p_supplier_id and farm_id = current_farm_id() and purchase_date between p_from and p_to
    union all
    select payment_date, 'payment', 'ادائیگی', -amount
    from supplier_payments where supplier_id = p_supplier_id and farm_id = current_farm_id() and payment_date between p_from and p_to
  )
  select
    e.d, e.entry_type, e.description, e.amount,
    o.balance + sum(e.amount) over (order by e.d, e.entry_type rows between unbounded preceding and current row)
  from entries e, opening o
  order by e.d, e.entry_type;
$$;

revoke execute on function public.report_supplier_ledger(uuid, date, date) from public;
revoke execute on function public.report_supplier_ledger(uuid, date, date) from anon;
grant execute on function public.report_supplier_ledger(uuid, date, date) to authenticated;

create or replace function public.animal_milk_ranking(p_from date, p_to date)
returns table (animal_id uuid, tag_number text, name text, total_milk numeric, daily_average numeric, rank bigint)
language sql
stable
set search_path = public
as $$
  select
    a.id, a.tag_number, a.name,
    coalesce(sum(m.total_qty), 0) as total_milk,
    case when count(distinct m.entry_date) > 0
      then coalesce(sum(m.total_qty), 0) / count(distinct m.entry_date) else 0 end as daily_average,
    rank() over (order by coalesce(sum(m.total_qty), 0) desc) as rank
  from animals a
  left join milk_entries m on m.animal_id = a.id and m.farm_id = current_farm_id() and m.entry_date between p_from and p_to
  where a.farm_id = current_farm_id() and a.deleted_at is null
  group by a.id, a.tag_number, a.name;
$$;

revoke execute on function public.animal_milk_ranking(date, date) from public;
revoke execute on function public.animal_milk_ranking(date, date) from anon;
grant execute on function public.animal_milk_ranking(date, date) to authenticated;
