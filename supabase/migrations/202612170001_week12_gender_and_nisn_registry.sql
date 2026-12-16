-- Week 12 Migration: Student Gender (L/P) & NISN Registry for Auto-Fill without School API

alter table public.users
  add column if not exists jenis_kelamin text check (jenis_kelamin in ('L', 'P'));

grant update (nisn, nama, email, avatar_path, class_name, major, jenis_kelamin)
  on table public.users to anon, authenticated;

create table if not exists public.nisn_registry (
  nisn text primary key,
  nama text not null,
  major text not null check (major in ('RPL', 'TKJ')),
  jenis_kelamin text not null check (jenis_kelamin in ('L', 'P')),
  class_name text,
  created_at timestamptz not null default now()
);

alter table public.nisn_registry enable row level security;

grant select on table public.nisn_registry to anon, authenticated;
grant insert, update, delete on table public.nisn_registry to anon, authenticated;

drop policy if exists nisn_registry_guru_write on public.nisn_registry;
create policy nisn_registry_guru_write
on public.nisn_registry for all to anon, authenticated
using ((select public.is_ukkmate_guru_or_admin()))
with check ((select public.is_ukkmate_guru_or_admin()));

create or replace function public.lookup_nisn_registry(p_nisn text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'nisn', r.nisn,
    'nama', r.nama,
    'major', r.major,
    'jenis_kelamin', r.jenis_kelamin,
    'class_name', r.class_name
  )
  from public.nisn_registry r
  where r.nisn = trim(p_nisn)
  limit 1;
$$;

grant execute on function public.lookup_nisn_registry(text)
  to anon, authenticated;
