-- =====================================================================
-- WORKSHEET 9 - PRAKTIK 5: tabel courses + Row Level Security
-- Jalankan di Supabase -> SQL Editor -> New query -> Run
-- (jalankan SETELAH supabase_profiles.sql)
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. TABEL courses (cocok dengan model Course di Flutter)
--    Flutter hanya mengirim: code, title, credits, status
--    owner_id terisi otomatis dengan id user yang login (auth.uid())
-- ---------------------------------------------------------------------
create table if not exists public.courses (
  id         integer generated always as identity primary key,
  owner_id   uuid not null default auth.uid()
             references auth.users(id) on delete cascade,
  code       text not null unique,
  title      text not null,
  credits    integer not null,
  status     text not null default 'planned',
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- 2. Fungsi bantu: apakah user yang login adalah admin?
-- ---------------------------------------------------------------------
create or replace function public.is_admin()
returns boolean
language sql stable
security definer set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

-- ---------------------------------------------------------------------
-- 3. AKTIFKAN RLS
-- ---------------------------------------------------------------------
alter table public.courses enable row level security;

drop policy if exists "courses_select_authenticated" on public.courses;
drop policy if exists "courses_insert_owner"         on public.courses;
drop policy if exists "courses_update_own"           on public.courses;
drop policy if exists "courses_delete_own"           on public.courses;
drop policy if exists "courses_admin_all"            on public.courses;

-- SELECT: semua user yang sudah login boleh membaca
create policy "courses_select_authenticated"
  on public.courses for select to authenticated
  using (true);

-- INSERT: owner_id harus sama dengan user yang login,
--         dan role harus owner / admin (seeker ditolak)
create policy "courses_insert_owner"
  on public.courses for insert to authenticated
  with check (
    auth.uid() = owner_id
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role in ('owner', 'admin')
    )
  );

-- UPDATE: hanya pemilik data
create policy "courses_update_own"
  on public.courses for update to authenticated
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

-- DELETE: hanya pemilik data
create policy "courses_delete_own"
  on public.courses for delete to authenticated
  using (auth.uid() = owner_id);

-- ADMIN: boleh mengelola seluruh data
create policy "courses_admin_all"
  on public.courses for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- ---------------------------------------------------------------------
-- 4. DATA CONTOH (dibuat dari SQL Editor, jadi owner_id diisi manual)
--    3 course milik owner (estetikbisnis), 2 course milik admin (abeliaryn)
--    Sesuaikan email jika akun ownermu berbeda.
-- ---------------------------------------------------------------------
insert into public.courses (owner_id, code, title, credits, status)
select p.id, v.code, v.title, v.credits, v.status
from public.profiles p
join (values
  ('estetikbisnis@gmail.com', 'IF101', 'Pemrograman Mobile', 3, 'active'),
  ('estetikbisnis@gmail.com', 'IF102', 'Basis Data',         3, 'active'),
  ('estetikbisnis@gmail.com', 'IF103', 'Struktur Data',      3, 'planned'),
  ('abeliaryn@gmail.com',     'IF201', 'Jaringan Komputer',  3, 'active'),
  ('abeliaryn@gmail.com',     'IF202', 'Kecerdasan Buatan',  3, 'planned')
) as v(email, code, title, credits, status) on v.email = p.email
on conflict (code) do nothing;

-- ---------------------------------------------------------------------
-- 5. Muat ulang schema cache API supaya tabel langsung terbaca
-- ---------------------------------------------------------------------
notify pgrst, 'reload schema';

-- ---------------------------------------------------------------------
-- 6. PEMERIKSAAN (ambil screenshot hasilnya untuk laporan)
-- ---------------------------------------------------------------------
-- a) RLS harus true
select relname, relrowsecurity
from pg_class
where relname = 'courses';

-- b) Daftar policy yang aktif
select tablename, policyname, cmd
from pg_policies
where schemaname = 'public' and tablename = 'courses'
order by policyname;

-- c) Isi tabel beserta pemiliknya
select c.id, c.code, c.title, c.status, p.email as owner_email
from public.courses c
left join public.profiles p on p.id = c.owner_id
order by c.id;