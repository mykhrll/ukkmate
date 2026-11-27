-- Week 8 Migration: Fix tasks update RLS, add exam_results schema & trusted score submission RPC

-- 1. Fix tasks update policy so students can mark their own tasks as pending, in_progress, or completed
drop policy if exists firebase_tasks_update_own on public.tasks;
create policy firebase_tasks_update_own
on public.tasks for update to anon, authenticated
using (
  (select public.is_ukkmate_firebase_user())
  and exists (
    select 1 from public.users u
    where u.id = tasks.user_id
      and u.firebase_uid = (select auth.jwt() ->> 'sub')
  )
)
with check (
  (select public.is_ukkmate_firebase_user())
  and status in ('pending', 'in_progress', 'completed')
  and exists (
    select 1 from public.users u
    where u.id = tasks.user_id
      and u.firebase_uid = (select auth.jwt() ->> 'sub')
  )
);

-- 2. Ensure exam_results table has columns for CBT score tracking
create table if not exists public.exam_results (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  session_id uuid references public.exam_sessions(id) on delete set null,
  package_title text not null default 'Simulasi UKK',
  category text not null default 'RPL',
  correct_answers integer not null default 0,
  incorrect_answers integer not null default 0,
  total_questions integer not null default 0,
  score integer not null default 0,
  passed boolean not null default false,
  created_at timestamptz not null default now()
);

alter table public.exam_results
  add column if not exists user_id uuid references public.users(id) on delete cascade;
alter table public.exam_results
  add column if not exists session_id uuid references public.exam_sessions(id) on delete set null;
alter table public.exam_results
  add column if not exists package_title text not null default 'Simulasi UKK';
alter table public.exam_results
  add column if not exists category text not null default 'RPL';
alter table public.exam_results
  add column if not exists correct_answers integer not null default 0;
alter table public.exam_results
  add column if not exists incorrect_answers integer not null default 0;
alter table public.exam_results
  add column if not exists total_questions integer not null default 0;
alter table public.exam_results
  add column if not exists score integer not null default 0;
alter table public.exam_results
  add column if not exists passed boolean not null default false;
alter table public.exam_results
  add column if not exists created_at timestamptz not null default now();

update public.exam_results er
set user_id = es.user_id
from public.exam_sessions es
where er.user_id is null
  and er.session_id = es.id;

alter table public.exam_results enable row level security;

-- Allow students to read only their own exam results; writes must go through trusted RPC
grant select on table public.exam_results to anon, authenticated;

drop policy if exists firebase_exam_results_read_own on public.exam_results;
create policy firebase_exam_results_read_own
on public.exam_results for select to anon, authenticated
using (
  (select public.is_ukkmate_firebase_user())
  and exists (
    select 1 from public.users u
    where u.id = exam_results.user_id
      and u.firebase_uid = (select auth.jwt() ->> 'sub')
  )
);

-- 3. Trusted server-side score calculation & exam completion RPC
create or replace function public.submit_exam_result(
  p_session_id uuid default null,
  p_package_title text default 'Simulasi UKK',
  p_category text default 'RPL',
  p_correct_answers integer default 0,
  p_incorrect_answers integer default 0,
  p_total_questions integer default 1
)
returns public.exam_results
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid;
  v_score integer;
  v_passed boolean;
  v_result public.exam_results;
begin
  if not public.is_ukkmate_firebase_user() then
    raise exception 'Unauthorized Firebase token';
  end if;

  select u.id into v_user_id
  from public.users u
  where u.firebase_uid = (auth.jwt() ->> 'sub');

  if v_user_id is null then
    raise exception 'User profile not found';
  end if;

  if p_total_questions <= 0 or p_correct_answers < 0 or p_incorrect_answers < 0
     or (p_correct_answers + p_incorrect_answers) > p_total_questions then
    raise exception 'Invalid exam answer counts';
  end if;

  v_score := round((p_correct_answers::numeric / p_total_questions::numeric) * 100)::integer;
  v_passed := v_score >= 75;

  if p_session_id is not null then
    update public.exam_sessions
    set finished_at = now(),
        status = 'completed'
    where id = p_session_id
      and user_id = v_user_id;
  end if;

  insert into public.exam_results (
    user_id,
    session_id,
    package_title,
    category,
    correct_answers,
    incorrect_answers,
    total_questions,
    score,
    passed
  )
  values (
    v_user_id,
    p_session_id,
    coalesce(nullif(trim(p_package_title), ''), 'Simulasi UKK'),
    coalesce(nullif(trim(p_category), ''), 'RPL'),
    p_correct_answers,
    p_incorrect_answers,
    p_total_questions,
    v_score,
    v_passed
  )
  returning * into v_result;

  return v_result;
end;
$$;

grant execute on function public.submit_exam_result(uuid, text, text, integer, integer, integer)
  to anon, authenticated;
