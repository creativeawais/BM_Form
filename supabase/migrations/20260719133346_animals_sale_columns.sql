alter table public.animals
  add column sale_date date,
  add column sale_price numeric(12,2),
  add column sold_to text,
  add column sale_notes text;

-- status already allows 'sold' via the existing check constraint; this adds
-- the requirement that a sold animal actually records when and for how much.
alter table public.animals
  add constraint animals_sold_requires_sale_info
  check (status <> 'sold' or (sale_date is not null and sale_price is not null));
