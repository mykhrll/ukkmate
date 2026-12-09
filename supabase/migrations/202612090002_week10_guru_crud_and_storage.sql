-- Week 10 Migration: Full Guru CRUD RLS for Materials, Packages, Questions, Classes, & Assignments Download

-- 1. Materials: allow guru/admin to insert, update, delete
grant insert, update, delete on table public.materials to anon, authenticated;

drop policy if exists firebase_materials_guru_write on public.materials;
create policy firebase_materials_guru_write
on public.materials for all to anon, authenticated
using ((select public.is_ukkmate_guru_or_admin()))
with check ((select public.is_ukkmate_guru_or_admin()));

-- 2. Allow guru/admin to delete exam_packages, questions, and classes
grant delete on table public.exam_packages to anon, authenticated;
grant delete on table public.questions to anon, authenticated;
grant delete on table public.classes to anon, authenticated;

drop policy if exists firebase_classes_guru_write on public.classes;
create policy firebase_classes_guru_write
on public.classes for all to anon, authenticated
using ((select public.is_ukkmate_guru_or_admin()))
with check ((select public.is_ukkmate_guru_or_admin()));

-- 3. Storage policies for Guru: upload materials & download student assignments
drop policy if exists firebase_materials_guru_storage on storage.objects;
create policy firebase_materials_guru_storage
on storage.objects for all to anon, authenticated
using (
  bucket_id = 'materials'
  and (select public.is_ukkmate_guru_or_admin())
)
with check (
  bucket_id = 'materials'
  and (select public.is_ukkmate_guru_or_admin())
);

drop policy if exists firebase_assignments_guru_read on storage.objects;
create policy firebase_assignments_guru_read
on storage.objects for select to anon, authenticated
using (
  bucket_id = 'assignments'
  and (select public.is_ukkmate_guru_or_admin())
);
