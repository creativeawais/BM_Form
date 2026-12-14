-- Two fixes bundled since both touch this function's signature:
-- 1. p_health_status was a single value, but the dashboard's "بیمار جانور"
--    count includes BOTH 'sick' and 'under_treatment' while the list only
--    filtered on one -- card said 5, list showed 3. Now takes text[].
-- 2. The animals.image_url -> image_path rename (previous migration) left
--    this function referencing a column that no longer exists; it would
--    fail at call time. Also added updated_at to the output, needed for
--    the image cache-busting query param on list cards.
drop function if exists public.list_animals(text, text, text, text, boolean, boolean, text, int, int);

create function public.list_animals(
  p_search text default null,
  p_status text default null,
  p_breed text default null,
  p_health_status text[] default null,
  p_is_milking boolean default null,
  p_is_pregnant boolean default null,
  p_sort text default 'created_desc',
  p_limit int default 20,
  p_offset int default 0
)
returns table (
  id uuid,
  farm_id uuid,
  tag_number text,
  name text,
  image_path text,
  animal_type text,
  breed text,
  gender text,
  date_of_birth date,
  purchase_date date,
  purchase_price numeric,
  source_seller text,
  color text,
  weight numeric,
  status text,
  is_milking boolean,
  is_pregnant boolean,
  health_status text,
  notes text,
  is_active boolean,
  created_at timestamptz,
  updated_at timestamptz,
  created_by uuid,
  deleted_at timestamptz,
  avg_daily_milk numeric
)
language plpgsql
stable
set search_path = public
as $$
declare
  v_farm_id uuid := current_farm_id();
begin
  return query
  with milk_avg as (
    select m.animal_id, avg(m.total_qty) as avg_qty
    from milk_entries m
    where m.farm_id = v_farm_id and m.entry_date >= current_date - 6
    group by m.animal_id
  )
  select
    a.id, a.farm_id, a.tag_number, a.name, a.image_path, a.animal_type, a.breed, a.gender,
    a.date_of_birth, a.purchase_date, a.purchase_price, a.source_seller, a.color, a.weight,
    a.status, a.is_milking, a.is_pregnant, a.health_status, a.notes, a.is_active,
    a.created_at, a.updated_at, a.created_by, a.deleted_at,
    coalesce(ma.avg_qty, 0) as avg_daily_milk
  from animals a
  left join milk_avg ma on ma.animal_id = a.id
  where a.farm_id = v_farm_id
    and a.deleted_at is null
    and (p_search is null or p_search = '' or a.name ilike '%' || p_search || '%' or a.tag_number ilike '%' || p_search || '%')
    and (p_status is null or a.status = p_status)
    and (p_breed is null or a.breed = p_breed)
    and (p_health_status is null or a.health_status = any(p_health_status))
    and (p_is_milking is null or a.is_milking = p_is_milking)
    and (p_is_pregnant is null or a.is_pregnant = p_is_pregnant)
  order by
    (case when p_sort = 'milk_desc' then coalesce(ma.avg_qty, 0) end) desc nulls last,
    (case when p_sort = 'milk_asc' then coalesce(ma.avg_qty, 0) end) asc nulls last,
    (case when p_sort = 'age' then a.date_of_birth end) asc nulls last,
    (case when p_sort = 'created_desc' or p_sort is null then a.created_at end) desc nulls last,
    a.created_at desc
  limit p_limit offset p_offset;
end;
$$;

revoke execute on function public.list_animals(text, text, text, text[], boolean, boolean, text, int, int) from public;
revoke execute on function public.list_animals(text, text, text, text[], boolean, boolean, text, int, int) from anon;
grant execute on function public.list_animals(text, text, text, text[], boolean, boolean, text, int, int) to authenticated;
