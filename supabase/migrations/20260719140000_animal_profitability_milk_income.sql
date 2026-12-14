-- Return shape is changing (new avg_price_per_litre column), so these need
-- DROP + CREATE rather than CREATE OR REPLACE.
drop function if exists public.animal_profitability(uuid);
drop function if exists public.animal_profitability_all();

-- Milk is pooled: every animal's milk goes into one shared supply for the
-- day and sales are made against that shared supply, not against a single
-- animal. There is no direct animal -> sale link and there never can be one
-- without weighing each animal's milk separately at sale time. Instead we
-- attribute income proportionally: on each day, an animal is credited with
-- the same share of that day's total sale income as its share of that day's
-- total milk volume. An animal that produced 20% of the farm's milk on a
-- given day is credited with 20% of that day's sale income, even though the
-- actual buyer/sale record has no idea which animal contributed what.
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
  avg_price_per_litre numeric,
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
  with farm_day_qty as (
    select farm_id, entry_date as d, sum(total_qty) as farm_qty
    from public.milk_entries
    where farm_id = current_farm_id()
    group by farm_id, entry_date
  ),
  -- total_amount (gross sale value) is used instead of received_amount, so
  -- an animal's attributed income reflects what its milk actually sold for,
  -- not how much of that sale has been collected yet -- unpaid credit sales
  -- still count as milk the animal produced value from.
  farm_day_income as (
    select farm_id, sale_date as d, sum(total_amount) as farm_income
    from public.milk_sales
    where farm_id = current_farm_id()
    group by farm_id, sale_date
  ),
  farm_day as (
    select fq.farm_id, fq.d, fq.farm_qty, coalesce(fi.farm_income, 0) as farm_income
    from farm_day_qty fq
    left join farm_day_income fi on fi.farm_id = fq.farm_id and fi.d = fq.d
  ),
  animal_day_qty as (
    select farm_id, animal_id, entry_date as d, sum(total_qty) as animal_qty
    from public.milk_entries
    where farm_id = current_farm_id()
    group by farm_id, animal_id, entry_date
  ),
  animal_day_income as (
    select
      adq.animal_id,
      adq.animal_qty,
      case
        when fd.farm_qty > 0 then (adq.animal_qty / fd.farm_qty) * fd.farm_income
        else 0
      end as animal_income
    from animal_day_qty adq
    join farm_day fd on fd.farm_id = adq.farm_id and fd.d = adq.d
  ),
  milk as (
    select
      animal_id,
      sum(animal_qty) as total_milk_qty,
      sum(animal_income) as milk_income
    from animal_day_income
    group by animal_id
  ),
  feed as (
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
    coalesce(milk.total_milk_qty, 0) as total_milk_qty,
    coalesce(milk.milk_income, 0) as milk_income,
    case
      when coalesce(milk.total_milk_qty, 0) > 0 then milk.milk_income / milk.total_milk_qty
      else 0
    end as avg_price_per_litre,
    coalesce(feed.feed_cost, 0) as feed_cost,
    coalesce(treat.treatment_cost, 0) as treatment_cost,
    coalesce(vacc.vaccination_cost, 0) as vaccination_cost,
    coalesce(exp.other_expenses, 0) as other_expenses,
    coalesce(feed.feed_cost, 0) + coalesce(treat.treatment_cost, 0) + coalesce(vacc.vaccination_cost, 0) + coalesce(exp.other_expenses, 0) as total_expenses,
    (coalesce(milk.milk_income, 0) + coalesce(a.sale_price, 0)) - (coalesce(a.purchase_price, 0) + coalesce(feed.feed_cost, 0) + coalesce(treat.treatment_cost, 0) + coalesce(vacc.vaccination_cost, 0) + coalesce(exp.other_expenses, 0)) as net_profit
  from public.animals a
  left join milk on milk.animal_id = a.id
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
  avg_price_per_litre numeric,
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
