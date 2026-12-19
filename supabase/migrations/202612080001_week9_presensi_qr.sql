-- Week 9 Fase 3 Migration: QR Exam Attendance (Presensi CBT Lab)

create table if not exists public.exam_attendance (
  id uuid primary key default gen_random_uuid(),
  session_id text not null,
  student_uid text not null,
  student_name text,
  package_title text,
  scanned_by uuid references public.users(id) on delete set null,
  scanned_at timestamptz not null default now(),
  unique (session_id, student_uid)
);

alter table public.exam_attendance enable row level security;

grant select, insert, update, delete on table public.exam_attendance to anon, authenticated;

drop policy if exists firebase_exam_attendance_guru_all on public.exam_attendance;
create policy firebase_exam_attendance_guru_all
on public.exam_attendance for all to anon, authenticated
using ((select public.is_ukkmate_guru_or_admin()))
with check ((select public.is_ukkmate_guru_or_admin()));

drop policy if exists firebase_exam_attendance_student_read on public.exam_attendance;
create policy firebase_exam_attendance_student_read
on public.exam_attendance for select to anon, authenticated
using (
  (select public.is_ukkmate_firebase_user())
  and student_uid = (select auth.jwt() ->> 'sub')
);
