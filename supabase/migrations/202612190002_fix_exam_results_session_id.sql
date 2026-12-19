-- Fix Week UAS: Drop NOT NULL constraint on legacy exam_results.exam_session_id column
-- so submit_exam_result RPC can store standalone CBT practice results safely.

do $$
begin
  if exists (
    select 1
    from information_schema.columns
    where table_schema = 'public'
      and table_name = 'exam_results'
      and column_name = 'exam_session_id'
  ) then
    execute 'alter table public.exam_results alter column exam_session_id drop not null';
  end if;
end $$;

-- Ensure submit_exam_result works cleanly whether exam_session_id exists or not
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
