-- Week 9 Prioritas 2 Migration: Classes, Class Members, & Guru/Admin Cross-Class RLS

-- 1. Create classes & class_members tables
create table if not exists public.classes (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  major text not null default 'RPL',
  academic_year text not null default '2026/2027',
  teacher_id uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.class_members (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  student_id uuid not null references public.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (class_id, student_id)
);

-- 2. Add optional class_name column on users for quick rombel filtering
alter table public.users
  add column if not exists class_name text;

grant update (nisn, nama, email, avatar_path, class_name)
  on table public.users to anon, authenticated;

-- 3. Security definer helper to check guru/admin role without triggering RLS recursion
create or replace function public.is_ukkmate_guru_or_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select
    public.is_ukkmate_firebase_user()
    and exists (
      select 1 from public.users u
      where u.firebase_uid = (auth.jwt() ->> 'sub')
        and u.role in ('guru', 'admin')
    );
$$;

grant execute on function public.is_ukkmate_guru_or_admin()
  to anon, authenticated;

-- 4. Enable RLS & policies for classes and class_members
alter table public.classes enable row level security;
alter table public.class_members enable row level security;

grant select, insert, update on table public.classes to anon, authenticated;
grant select, insert, delete on table public.class_members to anon, authenticated;

drop policy if exists firebase_classes_read on public.classes;
create policy firebase_classes_read
on public.classes for select to anon, authenticated
using ((select public.is_ukkmate_firebase_user()));

drop policy if exists firebase_classes_guru_write on public.classes;
create policy firebase_classes_guru_write
on public.classes for all to anon, authenticated
using ((select public.is_ukkmate_guru_or_admin()))
with check ((select public.is_ukkmate_guru_or_admin()));

drop policy if exists firebase_class_members_read on public.class_members;
create policy firebase_class_members_read
on public.class_members for select to anon, authenticated
using (
  (select public.is_ukkmate_guru_or_admin())
  or exists (
    select 1 from public.users u
    where u.id = class_members.student_id
      and u.firebase_uid = (select auth.jwt() ->> 'sub')
  )
);

drop policy if exists firebase_class_members_guru_write on public.class_members;
create policy firebase_class_members_guru_write
on public.class_members for all to anon, authenticated
using ((select public.is_ukkmate_guru_or_admin()))
with check ((select public.is_ukkmate_guru_or_admin()));

-- 5. Cross-class read & task/package management policies for Guru/Admin
drop policy if exists firebase_users_guru_read_students on public.users;
create policy firebase_users_guru_read_students
on public.users for select to anon, authenticated
using (
  (select public.is_ukkmate_guru_or_admin())
  and role = 'siswa'
);

drop policy if exists firebase_exam_results_guru_read on public.exam_results;
create policy firebase_exam_results_guru_read
on public.exam_results for select to anon, authenticated
using ((select public.is_ukkmate_guru_or_admin()));

drop policy if exists firebase_sessions_guru_read on public.exam_sessions;
create policy firebase_sessions_guru_read
on public.exam_sessions for select to anon, authenticated
using ((select public.is_ukkmate_guru_or_admin()));

grant insert on table public.tasks to anon, authenticated;
drop policy if exists firebase_tasks_guru_read on public.tasks;
create policy firebase_tasks_guru_read
on public.tasks for select to anon, authenticated
using ((select public.is_ukkmate_guru_or_admin()));

drop policy if exists firebase_tasks_guru_insert on public.tasks;
create policy firebase_tasks_guru_insert
on public.tasks for insert to anon, authenticated
with check ((select public.is_ukkmate_guru_or_admin()));

grant insert, update on table public.exam_packages to anon, authenticated;
grant insert, update on table public.questions to anon, authenticated;

drop policy if exists firebase_exam_packages_guru_write on public.exam_packages;
create policy firebase_exam_packages_guru_write
on public.exam_packages for all to anon, authenticated
using ((select public.is_ukkmate_guru_or_admin()))
with check ((select public.is_ukkmate_guru_or_admin()));

drop policy if exists firebase_questions_guru_write on public.questions;
create policy firebase_questions_guru_write
on public.questions for all to anon, authenticated
using ((select public.is_ukkmate_guru_or_admin()))
with check ((select public.is_ukkmate_guru_or_admin()));

-- 6. Seed default classes idempotently
insert into public.classes (id, name, major, academic_year)
values
  ('33333333-3333-4333-8333-333333333101', 'XII RPL 1', 'RPL', '2026/2027'),
  ('33333333-3333-4333-8333-333333333102', 'XII RPL 2', 'RPL', '2026/2027')
on conflict (id) do nothing;
