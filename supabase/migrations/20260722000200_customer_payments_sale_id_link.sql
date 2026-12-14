-- Mirrors supplier_payments.purchase_id: lets a sale's received_amount write
-- a linked customer_payments row, same as how a supplier purchase's
-- paid_amount already links via purchase_id. customer_balances() already
-- sums customer_payments.amount regardless of this column, so no RPC change
-- is needed -- this column exists purely so a sale's own payment row is
-- identifiable/traceable back to the sale that created it.
alter table public.customer_payments add column sale_id uuid references public.milk_sales(id) on delete set null;
