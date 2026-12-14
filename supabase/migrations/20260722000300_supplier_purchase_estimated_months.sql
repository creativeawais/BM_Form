alter table public.supplier_purchases
  add column estimated_months_lasting numeric check (estimated_months_lasting is null or estimated_months_lasting >= 0);
