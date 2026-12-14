-- Per-animal history is paginated (20/page), but "average and total" need to
-- reflect the animal's FULL history, not just whatever page is loaded.
-- A tiny aggregate query (one row back, not the whole table) instead of a
-- second RPC or client-side accumulation across pages.
create or replace function public.get_animal_milk_stats(p_animal_id uuid)
returns table (total_qty numeric, avg_qty numeric, entry_count bigint)
language sql
stable
set search_path = public
as $$
  select coalesce(sum(m.total_qty), 0), coalesce(avg(m.total_qty), 0), count(*)
  from milk_entries m
  where m.animal_id = p_animal_id and m.farm_id = current_farm_id();
$$;

revoke execute on function public.get_animal_milk_stats(uuid) from public;
revoke execute on function public.get_animal_milk_stats(uuid) from anon;
grant execute on function public.get_animal_milk_stats(uuid) to authenticated;
