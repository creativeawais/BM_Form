-- Client fix: multiple deliveries per customer per day (morning/afternoon/
-- evening), and a payment-edit-safe customer ledger. milk_sales already has
-- no unique(customer_id, sale_date) constraint, so multiple sales per day
-- were already allowed -- this just adds the dimension to record which one.
alter table public.milk_sales add column shift text not null default 'morning'
  check (shift in ('morning', 'afternoon', 'evening'));

-- received_amount/payment_status become trigger-maintained caches instead of
-- something the app writes directly. This is what makes editing or deleting
-- a payment transaction (or the sale's quantity/price) automatically
-- recompute correctly everywhere, with no app-side recalculation logic.
create or replace function public.recalc_sale_received()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_op = 'DELETE' then
    if old.sale_id is not null then
      update public.milk_sales
        set received_amount = coalesce((select sum(amount) from public.customer_payments where sale_id = old.sale_id), 0)
        where id = old.sale_id;
    end if;
    return old;
  end if;

  if new.sale_id is not null then
    update public.milk_sales
      set received_amount = coalesce((select sum(amount) from public.customer_payments where sale_id = new.sale_id), 0)
      where id = new.sale_id;
  end if;

  if tg_op = 'UPDATE' and old.sale_id is not null and old.sale_id is distinct from new.sale_id then
    update public.milk_sales
      set received_amount = coalesce((select sum(amount) from public.customer_payments where sale_id = old.sale_id), 0)
      where id = old.sale_id;
  end if;

  return new;
end;
$$;

drop trigger if exists customer_payments_recalc_sale on public.customer_payments;
create trigger customer_payments_recalc_sale
  after insert or update or delete on public.customer_payments
  for each row execute function public.recalc_sale_received();

-- Fires on every milk_sales insert/update (including the UPDATE the trigger
-- above performs), so payment_status always reflects the current
-- received_amount vs total_amount -- covers both a payment changing and the
-- sale's own quantity/price being edited.
create or replace function public.recalc_sale_status()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.received_amount <= 0 then
    new.payment_status := 'pending';
  elsif new.received_amount >= new.total_amount then
    new.payment_status := 'paid';
  else
    new.payment_status := 'partial';
  end if;
  return new;
end;
$$;

drop trigger if exists milk_sales_recalc_status on public.milk_sales;
create trigger milk_sales_recalc_status
  before insert or update on public.milk_sales
  for each row execute function public.recalc_sale_status();

-- Per-customer shift-wise daily history for the customer profile screen.
create or replace function public.customer_daily_milk_history(p_customer_id uuid, p_from date, p_to date)
returns table (
  sale_date date,
  morning_qty numeric,
  afternoon_qty numeric,
  evening_qty numeric,
  total_qty numeric,
  total_amount numeric,
  received_amount numeric,
  remaining_amount numeric
)
language sql
stable
set search_path = public
as $$
  select
    sale_date,
    coalesce(sum(quantity) filter (where shift = 'morning'), 0) as morning_qty,
    coalesce(sum(quantity) filter (where shift = 'afternoon'), 0) as afternoon_qty,
    coalesce(sum(quantity) filter (where shift = 'evening'), 0) as evening_qty,
    coalesce(sum(quantity), 0) as total_qty,
    coalesce(sum(total_amount), 0) as total_amount,
    coalesce(sum(received_amount), 0) as received_amount,
    coalesce(sum(total_amount), 0) - coalesce(sum(received_amount), 0) as remaining_amount
  from public.milk_sales
  where customer_id = p_customer_id
    and farm_id = current_farm_id()
    and sale_date between p_from and p_to
  group by sale_date
  order by sale_date desc;
$$;

revoke execute on function public.customer_daily_milk_history(uuid, date, date) from public;
revoke execute on function public.customer_daily_milk_history(uuid, date, date) from anon;
grant execute on function public.customer_daily_milk_history(uuid, date, date) to authenticated;
