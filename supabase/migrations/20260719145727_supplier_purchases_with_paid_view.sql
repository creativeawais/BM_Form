-- Phase 9 bug fix: a purchase row's paid/remaining/status must derive from
-- SUM(supplier_payments) linked to that purchase, not from
-- supplier_purchases.paid_amount -- the header balance already reads from
-- supplier_payments, and a payment recorded after purchase creation was
-- updating the header but not the purchase row, showing two different
-- answers on the same screen. paid_amount stays on the base table as a
-- legacy/display-only snapshot of what was paid at creation time; this view
-- is what the app should read from going forward.
--
-- security_invoker so the view runs under the querying user's own RLS
-- (Supabase's default view behavior would otherwise run as the view owner,
-- bypassing supplier_purchases'/supplier_payments' policies).
create or replace view public.supplier_purchases_with_paid
with (security_invoker = on) as
select
  p.*,
  coalesce(pay.paid_amount, 0) as actual_paid_amount,
  p.total_amount - coalesce(pay.paid_amount, 0) as actual_remaining_amount,
  case
    when coalesce(pay.paid_amount, 0) <= 0 then 'pending'
    when coalesce(pay.paid_amount, 0) >= p.total_amount then 'paid'
    else 'partial'
  end as actual_payment_status
from public.supplier_purchases p
left join (
  select purchase_id, sum(amount) as paid_amount
  from public.supplier_payments
  where purchase_id is not null
  group by purchase_id
) pay on pay.purchase_id = p.id;

revoke all on public.supplier_purchases_with_paid from public;
revoke all on public.supplier_purchases_with_paid from anon;
grant select on public.supplier_purchases_with_paid to authenticated;
