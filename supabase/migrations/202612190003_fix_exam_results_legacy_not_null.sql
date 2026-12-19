-- Fix Week UAS: Drop NOT NULL constraint on ALL legacy columns in public.exam_results
-- that are not inserted by public.submit_exam_result (e.g. exam_session_id, question_id, etc.).

do $$
declare
  v_col record;
begin
  for v_col in
    select c.column_name
    from information_schema.columns c
    where c.table_schema = 'public'
      and c.table_name = 'exam_results'
      and c.is_nullable = 'NO'
      and c.is_identity = 'NO'
      and c.column_default is null
      and c.column_name not in (
        'id',
        'user_id',
        'package_title',
        'category',
        'correct_answers',
        'incorrect_answers',
        'total_questions',
        'score',
        'passed',
        'created_at'
      )
  loop
    execute format(
      'alter table public.exam_results alter column %I drop not null',
      v_col.column_name
    );
    raise notice 'Dropped NOT NULL from exam_results.%', v_col.column_name;
  end loop;
end $$;

-- Also ensure the remaining active columns are clean and inspect the resulting schema
select column_name, data_type, is_nullable, column_default
from information_schema.columns
where table_schema = 'public'
  and table_name = 'exam_results'
order by ordinal_position;
