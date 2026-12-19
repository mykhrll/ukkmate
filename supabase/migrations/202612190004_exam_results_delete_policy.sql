-- Allow students to delete their own exam_results rows (and guru/admin to manage)
-- so deleting exam history in RiwayatScreen is immediately reflected on Portal Guru.

grant delete on table public.exam_results to anon, authenticated;

drop policy if exists firebase_exam_results_delete_own on public.exam_results;
create policy firebase_exam_results_delete_own
on public.exam_results for delete to anon, authenticated
using (
  (select public.is_ukkmate_firebase_user())
  and exists (
    select 1
    from public.users u
    where u.id = exam_results.user_id
      and u.firebase_uid = (auth.jwt() ->> 'sub')
  )
);

drop policy if exists firebase_exam_results_guru_delete on public.exam_results;
create policy firebase_exam_results_guru_delete
on public.exam_results for delete to anon, authenticated
using ((select public.is_ukkmate_guru_or_admin()));
