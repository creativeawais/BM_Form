-- Farm-wide first; animal_profitability(id) is a thin filter over this so
-- the aggregation logic only lives in one place. Both are single-query
-- (CTEs + joins), no per-row RPC calls.
create or replace function public.animal_profitability_all()
returns table (
  animal_id uuid,
  tag_number text,
  name text,
  purchase_price numeric,
  sale_price numeric,
  days_owned integer,
  total_milk_qty numeric,
  milk_income numeric,
  feed_cost numeric,
  treatment_cost numeric,
  vaccination_cost numeric,
  other_expenses numeric,
  total_expenses numeric,
  net_profit numeric
)
language sql
stable
set search_path = public
as $$
  with feed as (
    select animal_id, sum(total_cost) as feed_cost
    from public.animal_daily_feed
    where farm_id = current_farm_id()
    group by animal_id
  ),
  treat as (
    select t.animal_id, sum(coalesce(t.treatment_cost, 0) + coalesce(t.doctor_fee, 0) + coalesce(tm.med_cost, 0)) as treatment_cost
    from public.animal_treatments t
    left join (
      select treatment_id, sum(cost) as med_cost
      from public.treatment_medicines
      where farm_id = current_farm_id()
      group by treatment_id
    ) tm on tm.treatment_id = t.id
    where t.farm_id = current_farm_id()
    group by t.animal_id
  ),
  vacc as (
    select animal_id, sum(cost) as vaccination_cost
    from public.vaccinations
    where farm_id = current_farm_id()
    group by animal_id
  ),
  exp as (
    select animal_id, sum(amount) as other_expenses
    from public.expenses
    where farm_id = current_farm_id() and animal_id is not null
    group by animal_id
  )
  select
    a.id,
    a.tag_number,
    a.name,
    a.purchase_price,
    a.sale_price,
    (coalesce(a.sale_date, current_date) - a.purchase_date) as days_owned,
    -- milk_sales has no animal_id column yet (no per-animal attribution
    -- exists in the schema) -- total_milk_qty/milk_income return 0 until a
    -- future phase links sales back to animals.
    0::numeric as total_milk_qty,
    0::numeric as milk_income,
    coalesce(feed.feed_cost, 0) as feed_cost,
    coalesce(treat.treatment_cost, 0) as treatment_cost,
    coalesce(vacc.vaccination_cost, 0) as vaccination_cost,
    coalesce(exp.other_expenses, 0) as other_expenses,
    coalesce(feed.feed_cost, 0) + coalesce(treat.treatment_cost, 0) + coalesce(vacc.vaccination_cost, 0) + coalesce(exp.other_expenses, 0) as total_expenses,
    (0 + coalesce(a.sale_price, 0)) - (coalesce(a.purchase_price, 0) + coalesce(feed.feed_cost, 0) + coalesce(treat.treatment_cost, 0) + coalesce(vacc.vaccination_cost, 0) + coalesce(exp.other_expenses, 0)) as net_profit
  from public.animals a
  left join feed on feed.animal_id = a.id
  left join treat on treat.animal_id = a.id
  left join vacc on vacc.animal_id = a.id
  left join exp on exp.animal_id = a.id
  where a.farm_id = current_farm_id();
$$;

revoke execute on function public.animal_profitability_all() from public;
revoke execute on function public.animal_profitability_all() from anon;
grant execute on function public.animal_profitability_all() to authenticated;

create or replace function public.animal_profitability(p_animal_id uuid)
returns table (
  animal_id uuid,
  tag_number text,
  name text,
  purchase_price numeric,
  sale_price numeric,
  days_owned integer,
  total_milk_qty numeric,
  milk_income numeric,
  feed_cost numeric,
  treatment_cost numeric,
  vaccination_cost numeric,
  other_expenses numeric,
  total_expenses numeric,
  net_profit numeric
)
language sql
stable
set search_path = public
as $$
  select * from public.animal_profitability_all() where animal_id = p_animal_id;
$$;

revoke execute on function public.animal_profitability(uuid) from public;
revoke execute on function public.animal_profitability(uuid) from anon;
grant execute on function public.animal_profitability(uuid) to authenticated;
