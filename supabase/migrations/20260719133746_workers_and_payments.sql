-- Farm labourers, intentionally NOT tied to profiles/auth.users -- these
-- people never log into the app.
create table public.workers (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  name text not null,
  phone text,
  cnic text,
  role text,
  monthly_salary numeric(12,2),
  join_date date,
  is_active boolean not null default true,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  created_by uuid references auth.users(id) on delete set null default auth.uid()
);

create index workers_farm_id_idx on public.workers(farm_id);

create trigger workers_set_updated_at
  before update on public.workers
  for each row execute function public.set_updated_at();

create table public.worker_payments (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references public.farms(id),
  worker_id uuid not null references public.workers(id),
  payment_date date not null default current_date,
  amount numeric(12,2) not null check (amount > 0),
  payment_type text not null check (payment_type in ('salary', 'advance', 'bonus', 'deduction')),
  for_month date,
  payment_method text check (payment_method in ('cash', 'bank', 'easypaisa', 'jazzcash', 'other')),
  notes text,
  created_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now()
);

create index worker_payments_farm_id_idx on public.worker_payments(farm_id);
create index worker_payments_worker_id_idx on public.worker_payments(worker_id);
create index worker_payments_payment_date_idx on public.worker_payments(payment_date);
create index worker_payments_for_month_idx on public.worker_payments(for_month);

-- Falls back to payment_date when for_month isn't set, so ad-hoc payments
-- still land in the right month's bucket.
create or replace function public.worker_balances(p_month date default current_date)
returns table (
  worker_id uuid,
  worker_name text,
  monthly_salary numeric,
  total_advances numeric,
  total_salary_paid numeric,
  remaining_payable numeric
)
language sql
stable
set search_path = public
as $$
  select
    w.id,
    w.name,
    coalesce(w.monthly_salary, 0) as monthly_salary,
    coalesce(adv.total_advances, 0) as total_advances,
    coalesce(sal.total_salary_paid, 0) as total_salary_paid,
    coalesce(w.monthly_salary, 0) - coalesce(adv.total_advances, 0) - coalesce(sal.total_salary_paid, 0) as remaining_payable
  from public.workers w
  left join (
    select worker_id, sum(amount) as total_advances
    from public.worker_payments
    where farm_id = current_farm_id()
      and payment_type = 'advance'
      and date_trunc('month', coalesce(for_month, payment_date)) = date_trunc('month', p_month)
    group by worker_id
  ) adv on adv.worker_id = w.id
  left join (
    select worker_id, sum(amount) as total_salary_paid
    from public.worker_payments
    where farm_id = current_farm_id()
      and payment_type = 'salary'
      and date_trunc('month', coalesce(for_month, payment_date)) = date_trunc('month', p_month)
    group by worker_id
  ) sal on sal.worker_id = w.id
  where w.farm_id = current_farm_id();
$$;

revoke execute on function public.worker_balances(date) from public;
revoke execute on function public.worker_balances(date) from anon;
grant execute on function public.worker_balances(date) to authenticated;

do $do$
declare
  t text;
  general_tables text[] := array['workers', 'worker_payments'];
begin
  foreach t in array general_tables loop
    execute format('alter table public.%I enable row level security', t);
    execute format(
      'create policy %I on public.%I for select using (farm_id = current_farm_id())',
      t || '_select_farm', t
    );
    execute format(
      'create policy %I on public.%I for insert with check (farm_id = current_farm_id())',
      t || '_insert_farm', t
    );
    execute format(
      'create policy %I on public.%I for update using (farm_id = current_farm_id()) with check (farm_id = current_farm_id())',
      t || '_update_farm', t
    );
    execute format(
      'create policy %I on public.%I for delete using (farm_id = current_farm_id() and is_admin())',
      t || '_delete_admin', t
    );
  end loop;
end;
$do$;
