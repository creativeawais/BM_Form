-- Mirrors supplier_balances() exactly -- total_purchased from milk_sales
-- (customer's gross sales), total_paid from customer_payments, opening
-- balance kept separate from total_purchased (a starting debt, not a
-- purchase) and only folded into remaining_balance.
create or replace function public.customer_balances()
returns table (
  customer_id uuid,
  customer_name text,
  total_purchased numeric,
  total_paid numeric,
  remaining_balance numeric
)
language sql
stable
set search_path = public
as $$
  select
    c.id,
    c.name,
    coalesce(s.total_purchased, 0) as total_purchased,
    coalesce(pay.total_paid, 0) as total_paid,
    c.opening_balance + coalesce(s.total_purchased, 0) - coalesce(pay.total_paid, 0) as remaining_balance
  from public.customers c
  left join (
    select customer_id, sum(total_amount) as total_purchased
    from public.milk_sales
    where farm_id = current_farm_id()
    group by customer_id
  ) s on s.customer_id = c.id
  left join (
    select customer_id, sum(amount) as total_paid
    from public.customer_payments
    where farm_id = current_farm_id()
    group by customer_id
  ) pay on pay.customer_id = c.id
  where c.farm_id = current_farm_id();
$$;

revoke execute on function public.customer_balances() from public;
revoke execute on function public.customer_balances() from anon;
grant execute on function public.customer_balances() to authenticated;
