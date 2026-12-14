-- New table for whole-herd "collective" milk entry, for farmers who want to
-- write down one combined number per time-slot instead of splitting it
-- across individual animals. Deliberately a SEPARATE table (not a nullable
-- animal_id on milk_entries) so the existing (farm_id, animal_id, entry_date)
-- unique constraint and upsert logic on milk_entries stay untouched, and so
-- per-animal rankings/reports naturally exclude collective totals (they're
-- not attributable to any animal) without extra filtering.
create table public.milk_collective_entries (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  entry_date date not null,
  morning_qty numeric(10,2) not null default 0 check (morning_qty >= 0),
  evening_qty numeric(10,2) not null default 0 check (evening_qty >= 0),
  afternoon_qty numeric(10,2) not null default 0 check (afternoon_qty >= 0),
  total_qty numeric(10,2) generated always as (morning_qty + evening_qty + afternoon_qty) stored,
  notes text,
  created_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (farm_id, entry_date)
);

create index milk_collective_entries_farm_id_idx on public.milk_collective_entries(farm_id);
create index milk_collective_entries_entry_date_idx on public.milk_collective_entries(entry_date);

create trigger milk_collective_entries_set_updated_at
  before update on public.milk_collective_entries
  for each row execute function public.set_updated_at();

alter table public.milk_collective_entries enable row level security;

create policy milk_collective_entries_select_farm on public.milk_collective_entries
  for select using (farm_id = public.current_farm_id());
create policy milk_collective_entries_insert_farm on public.milk_collective_entries
  for insert with check (farm_id = public.current_farm_id());
create policy milk_collective_entries_update_farm on public.milk_collective_entries
  for update using (farm_id = public.current_farm_id()) with check (farm_id = public.current_farm_id());
create policy milk_collective_entries_delete_admin on public.milk_collective_entries
  for delete using (farm_id = public.current_farm_id() and public.is_admin());

drop trigger if exists milk_collective_entries_audit_trigger on public.milk_collective_entries;
create trigger milk_collective_entries_audit_trigger
  after insert or update or delete on public.milk_collective_entries
  for each row execute function public.audit_trigger_fn();

-- Dashboard: total milk produced + the 7-day chart must include collective
-- entries too, not just per-animal rows -- otherwise a farmer who switches
-- to collective entry would see production silently drop to zero.
create or replace function public.get_dashboard_summary(p_start_date date, p_end_date date)
returns jsonb
language plpgsql
stable
set search_path to 'public'
as $function$
declare
  v_farm_id uuid := current_farm_id();
  v_milk_produced numeric;
  v_milk_sold numeric;
  v_income numeric;
  v_expenses numeric;
  v_total_animals int;
  v_milking_animals int;
  v_sick_animals int;
  v_chart jsonb;
begin
  select coalesce(sum(total_qty), 0) into v_milk_produced
  from milk_entries
  where farm_id = v_farm_id and entry_date between p_start_date and p_end_date;

  v_milk_produced := v_milk_produced + (
    select coalesce(sum(total_qty), 0) from milk_collective_entries
    where farm_id = v_farm_id and entry_date between p_start_date and p_end_date
  );

  select coalesce(sum(quantity), 0), coalesce(sum(received_amount), 0)
  into v_milk_sold, v_income
  from milk_sales
  where farm_id = v_farm_id and sale_date between p_start_date and p_end_date;

  select coalesce(sum(total_cost), 0) into v_expenses
  from animal_daily_feed
  where farm_id = v_farm_id and feed_date between p_start_date and p_end_date;

  select count(*) into v_total_animals
  from animals
  where farm_id = v_farm_id and is_active and deleted_at is null;

  select count(*) into v_milking_animals
  from animals
  where farm_id = v_farm_id and is_milking and deleted_at is null;

  select count(*) into v_sick_animals
  from animals
  where farm_id = v_farm_id
    and health_status in ('sick', 'under_treatment')
    and deleted_at is null;

  select coalesce(
    jsonb_agg(jsonb_build_object('day', d::date, 'qty', coalesce(m.total, 0) + coalesce(c.total, 0)) order by d),
    '[]'::jsonb
  )
  into v_chart
  from generate_series((p_end_date - 6)::timestamp, p_end_date::timestamp, interval '1 day') as d
  left join (
    select entry_date, sum(total_qty) as total
    from milk_entries
    where farm_id = v_farm_id and entry_date between p_end_date - 6 and p_end_date
    group by entry_date
  ) m on m.entry_date = d::date
  left join (
    select entry_date, sum(total_qty) as total
    from milk_collective_entries
    where farm_id = v_farm_id and entry_date between p_end_date - 6 and p_end_date
    group by entry_date
  ) c on c.entry_date = d::date;

  return jsonb_build_object(
    'milk_produced', v_milk_produced,
    'milk_sold', v_milk_sold,
    'income', v_income,
    'expenses', v_expenses,
    'profit', v_income - v_expenses,
    'total_animals', v_total_animals,
    'milking_animals', v_milking_animals,
    'sick_animals', v_sick_animals,
    'chart', v_chart
  );
end;
$function$;

-- Milk production report: total/morning/evening/afternoon/daily_average/
-- date_series must include collective entries. highest_animal, lowest_animal
-- and animal_series stay per-animal only (collective milk isn't attributable
-- to any single animal by design).
create or replace function public.report_milk_production(p_from date, p_to date)
returns jsonb
language sql
stable
set search_path = public
as $$
  select jsonb_build_object(
    'total_milk', coalesce((select sum(total_qty) from milk_entries where farm_id = current_farm_id() and entry_date between p_from and p_to), 0)
      + coalesce((select sum(total_qty) from milk_collective_entries where farm_id = current_farm_id() and entry_date between p_from and p_to), 0),
    'morning_total', coalesce((select sum(morning_qty) from milk_entries where farm_id = current_farm_id() and entry_date between p_from and p_to), 0)
      + coalesce((select sum(morning_qty) from milk_collective_entries where farm_id = current_farm_id() and entry_date between p_from and p_to), 0),
    'evening_total', coalesce((select sum(evening_qty) from milk_entries where farm_id = current_farm_id() and entry_date between p_from and p_to), 0)
      + coalesce((select sum(evening_qty) from milk_collective_entries where farm_id = current_farm_id() and entry_date between p_from and p_to), 0),
    'afternoon_total', coalesce((select sum(afternoon_qty) from milk_entries where farm_id = current_farm_id() and entry_date between p_from and p_to), 0)
      + coalesce((select sum(afternoon_qty) from milk_collective_entries where farm_id = current_farm_id() and entry_date between p_from and p_to), 0),
    'daily_average', case when (
        select count(distinct entry_date) from (
          select entry_date from milk_entries where farm_id = current_farm_id() and entry_date between p_from and p_to
          union
          select entry_date from milk_collective_entries where farm_id = current_farm_id() and entry_date between p_from and p_to
        ) d
      ) > 0
      then (
        coalesce((select sum(total_qty) from milk_entries where farm_id = current_farm_id() and entry_date between p_from and p_to), 0)
        + coalesce((select sum(total_qty) from milk_collective_entries where farm_id = current_farm_id() and entry_date between p_from and p_to), 0)
      ) / (
        select count(distinct entry_date) from (
          select entry_date from milk_entries where farm_id = current_farm_id() and entry_date between p_from and p_to
          union
          select entry_date from milk_collective_entries where farm_id = current_farm_id() and entry_date between p_from and p_to
        ) d
      )
      else 0 end,
    'highest_animal', (
      select jsonb_build_object('animal_id', s.animal_id, 'tag_number', a.tag_number, 'name', a.name, 'total', s.total)
      from (
        select animal_id, sum(total_qty) as total from milk_entries
        where farm_id = current_farm_id() and entry_date between p_from and p_to
        group by animal_id order by total desc limit 1
      ) s
      join animals a on a.id = s.animal_id
    ),
    'lowest_animal', (
      select jsonb_build_object('animal_id', s.animal_id, 'tag_number', a.tag_number, 'name', a.name, 'total', s.total)
      from (
        select animal_id, sum(total_qty) as total from milk_entries
        where farm_id = current_farm_id() and entry_date between p_from and p_to
        group by animal_id order by total asc limit 1
      ) s
      join animals a on a.id = s.animal_id
    ),
    'date_series', (
      select coalesce(jsonb_agg(jsonb_build_object('date', dt, 'total', total) order by dt), '[]'::jsonb)
      from (
        select coalesce(m.entry_date, c.entry_date) as dt, coalesce(m.total, 0) + coalesce(c.total, 0) as total
        from (
          select entry_date, sum(total_qty) as total from milk_entries
          where farm_id = current_farm_id() and entry_date between p_from and p_to
          group by entry_date
        ) m
        full outer join (
          select entry_date, sum(total_qty) as total from milk_collective_entries
          where farm_id = current_farm_id() and entry_date between p_from and p_to
          group by entry_date
        ) c on c.entry_date = m.entry_date
      ) x
    ),
    'animal_series', (
      select coalesce(jsonb_agg(jsonb_build_object('animal_id', animal_id, 'tag_number', tag_number, 'name', name, 'total', total) order by total desc), '[]'::jsonb)
      from (
        select m.animal_id, a.tag_number, a.name, sum(m.total_qty) as total
        from milk_entries m join animals a on a.id = m.animal_id
        where m.farm_id = current_farm_id() and m.entry_date between p_from and p_to
        group by m.animal_id, a.tag_number, a.name
      ) y
    )
  );
$$;

revoke execute on function public.report_milk_production(date, date) from public;
revoke execute on function public.report_milk_production(date, date) from anon;
grant execute on function public.report_milk_production(date, date) to authenticated;
