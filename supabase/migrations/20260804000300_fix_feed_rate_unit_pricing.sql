-- Bug fix: the previous migration (daily_feed_automation) seeded
-- sodium/calcium/white_gold's rate_per_unit as the client's stated "price
-- per 100g dose" (14/64/10) directly. But this table's cost formula has
-- always been total_cost = quantity * rate_per_unit, with quantity carried
-- in GRAMS (default_qty = 100) -- so rate_per_unit must be the price PER
-- GRAM, not per 100g dose. That mistake computed 100g * Rs14 = Rs1400/cow
-- instead of the intended Rs14/cow (14x too high, same for the other two),
-- which is exactly what produced the reported Rs86,250 vs the correct
-- Rs7,842: 9 cows x (1400+6400+1000) + pooled wanda/silage(~7050) = 86,250.
-- The pooled items (wanda/silage) were already correct -- only the three
-- fixed-dose items need the per-gram correction (14/100, 64/100, 10/100).
do $do$
declare
  f record;
  t jsonb;
  v_targets jsonb := '[
    {"item_key":"sodium","rate":0.14,"qty":100},
    {"item_key":"calcium","rate":0.10,"qty":100},
    {"item_key":"white_gold","rate":0.64,"qty":100}
  ]'::jsonb;
begin
  for f in select id from public.farms loop
    for t in select * from jsonb_array_elements(v_targets) loop
      update public.feed_rates
        set is_active = false
        where farm_id = f.id and item_key = (t->>'item_key') and is_active;

      insert into public.feed_rates (farm_id, item_key, item_name_urdu, default_qty, unit, rate_per_unit, is_pooled, effective_from, is_active)
      select f.id, item_key, item_name_urdu, (t->>'qty')::numeric, unit, (t->>'rate')::numeric, is_pooled, current_date, true
      from public.feed_rates
      where farm_id = f.id and item_key = (t->>'item_key')
      order by effective_from desc
      limit 1;
    end loop;
  end loop;
end;
$do$;

-- Correct the already-generated wrong entries in place (matches the exact
-- wrong values this bug produced, so it can't touch unrelated legitimate
-- data). total_cost recomputes automatically (generated column).
update public.animal_daily_feed
  set rate_per_unit = rate_per_unit / 100
  where item_key in ('sodium', 'calcium', 'white_gold')
    and rate_per_unit in (14, 64, 10);
