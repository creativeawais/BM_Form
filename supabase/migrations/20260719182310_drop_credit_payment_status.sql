-- Phase 12 fix 0b: drop the unused 'credit' payment_status on milk_sales.
update public.milk_sales set payment_status = 'pending' where payment_status = 'credit';

alter table public.milk_sales drop constraint milk_sales_payment_status_check;
alter table public.milk_sales
  add constraint milk_sales_payment_status_check
  check (payment_status = any (array['paid', 'partial', 'pending']));
