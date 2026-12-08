-- Week 9 Auth Enhancement: NISN/NIP Login Resolution & Student Major (RPL/TKJ)

alter table public.users
  add column if not exists nip text unique,
  add column if not exists major text;

grant update (nisn, nama, email, avatar_path, class_name, major)
  on table public.users to anon, authenticated;

-- Resolve email by NISN (siswa) or NIP (guru) before Firebase Auth sign-in.
create or replace function public.resolve_login_email(p_identifier text)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select u.email
  from public.users u
  where u.nisn = trim(p_identifier)
     or u.nip = trim(p_identifier)
  limit 1;
$$;

grant execute on function public.resolve_login_email(text)
  to anon, authenticated;

-- Contoh Admin: Menambahkan / menautkan akun Guru (NIP 18 digit)
-- 1. Buat user di Firebase Console -> Authentication -> Users -> Add user (email + password), lalu salin User UID.
-- 2. Jalankan SQL berikut di Supabase SQL Editor:
-- insert into public.users (firebase_uid, email, nama, nip, role, major)
-- values (
--   'ISI_FIREBASE_UID_GURU',
--   'guru.rpl@smkn1.sch.id',
--   'Nama Guru Pendamping',
--   '198501012010011001',
--   'guru',
--   'RPL'
-- )
-- on conflict (firebase_uid) where firebase_uid is not null do update
-- set nip = excluded.nip,
--     role = 'guru',
--     nama = excluded.nama,
--     email = excluded.email,
--     major = excluded.major;
