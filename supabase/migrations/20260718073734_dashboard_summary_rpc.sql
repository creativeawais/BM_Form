-- Single round-trip dashboard summary: date-scoped totals, always-current
-- animal counts, and a 7-day milk production trend ending at p_end_date.
-- SECURITY INVOKER (the default) on purpose: this runs as the calling user,
-- so RLS still applies to every SELECT inside even though we also filter by
-- farm_id explicitly -- belt and suspenders.
create or replace function public.get_dashboard_summary(p_start_date date, p_end_date date)
returns jsonb
language plpgsql
stable
set search_path = public
as $$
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

  select coalesce(sum(quantity), 0), coalesce(sum(received_amount), 0)
  into v_milk_sold, v_income
  from milk_sales
  where farm_id = v_farm_id and sale_date between p_start_date and p_end_date;

  select coalesce(sum(amount), 0) into v_expenses
  from expenses
  where farm_id = v_farm_id
    and expense_date between p_start_date and p_end_date
    and deleted_at is null;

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
    jsonb_agg(jsonb_build_object('day', d::date, 'qty', coalesce(m.total, 0)) order by d),
    '[]'::jsonb
  )
  into v_chart
  from generate_series((p_end_date - 6)::timestamp, p_end_date::timestamp, interval '1 day') as d
  left join (
    select entry_date, sum(total_qty) as total
    from milk_entries
    where farm_id = v_farm_id and entry_date between p_end_date - 6 and p_end_date
    group by entry_date
  ) m on m.entry_date = d::date;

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
$$;

revoke execute on function public.get_dashboard_summary(date, date) from public;
revoke execute on function public.get_dashboard_summary(date, date) from anon;
grant execute on function public.get_dashboard_summary(date, date) to authenticated;
