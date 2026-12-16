do $$
declare
  a_id   uuid;  -- User A  = owner pertama (pemilik IF101)
  b_id   uuid;  -- User B  = owner KEDUA (otomatis dicari)
  s_id   uuid;  -- Seeker
  adm_id uuid;  -- Admin
  n      integer;
  rep    text := '';
begin
  -- 1) Ambil ID semua user (dilakukan sebagai superuser, sebelum pindah role)
  select id into a_id   from auth.users where email = 'estetikbisnis@gmail.com';
  select id into s_id   from auth.users where email = 'ayu.jelantik@student.undiksha.ac.id';
  select id into adm_id from auth.users where email = 'abeliaryn@gmail.com';
  select id into b_id   from public.profiles
   where role = 'owner' and email <> 'estetikbisnis@gmail.com'
   order by email limit 1;

  if a_id is null or s_id is null or adm_id is null then
    raise exception 'Akun A / seeker / admin tidak ditemukan. Cek email di bagian atas skrip.';
  end if;
  if b_id is null then
    raise exception 'User B (owner kedua) belum ada. Kerjakan LANGKAH 1 dulu.';
  end if;

  ------------------------------------------------------------------
  -- TEST 1-2: USER A (pemilik data)
  ------------------------------------------------------------------
  perform set_config('request.jwt.claims',
    json_build_object('sub', a_id, 'role', 'authenticated')::text, true);
  set local role authenticated;

  select count(*) into n from public.courses;
  rep := rep || format(E'1. User A melihat data           : %s baris -> %s\n',
    n, case when n > 0 then 'ALLOWED (sesuai)' else 'GAGAL' end);

  update public.courses set title = 'DIUBAH USER A' where code = 'IF101';
  get diagnostics n = row_count;
  rep := rep || format(E'2. User A mengedit IF101 (miliknya): %s baris berubah -> %s\n',
    n, case when n = 1 then 'ALLOWED (sesuai)' else 'GAGAL' end);

  ------------------------------------------------------------------
  -- TEST 3-6: USER B (owner lain)
  ------------------------------------------------------------------
  perform set_config('request.jwt.claims',
    json_build_object('sub', b_id, 'role', 'authenticated')::text, true);

  select count(*) into n from public.courses;
  rep := rep || format(E'3. User B melihat data           : %s baris -> %s\n',
    n, case when n > 0 then 'ALLOWED (sesuai)' else 'GAGAL' end);

  update public.courses set title = 'DIUBAH USER B' where code = 'IF101';
  get diagnostics n = row_count;
  rep := rep || format(E'4. User B mengedit IF101 milik A  : %s baris berubah -> %s\n',
    n, case when n = 0 then 'DENIED (sesuai)' else 'GAGAL: RLS BOCOR' end);

  delete from public.courses where code = 'IF101';
  get diagnostics n = row_count;
  rep := rep || format(E'5. User B menghapus IF101 milik A : %s baris terhapus -> %s\n',
    n, case when n = 0 then 'DENIED (sesuai)' else 'GAGAL: RLS BOCOR' end);

  begin
    insert into public.courses (owner_id, code, title, credits)
    values (a_id, 'HACK1', 'Course palsu atas nama A', 3);
    rep := rep || E'6. User B INSERT atas nama User A  : GAGAL: INSERT berhasil\n';
  exception when insufficient_privilege then
    rep := rep || format(E'6. User B INSERT atas nama User A  : DENIED (sesuai) [%s] %s\n',
      sqlstate, sqlerrm);
  end;

  ------------------------------------------------------------------
  -- TEST 7-8: SEEKER
  ------------------------------------------------------------------
  perform set_config('request.jwt.claims',
    json_build_object('sub', s_id, 'role', 'authenticated')::text, true);

  begin
    insert into public.courses (owner_id, code, title, credits)
    values (s_id, 'HACK2', 'Seeker menambah course', 3);
    rep := rep || E'7. Seeker INSERT course            : GAGAL: INSERT berhasil\n';
  exception when insufficient_privilege then
    rep := rep || format(E'7. Seeker INSERT course            : DENIED (sesuai) [%s]\n', sqlstate);
  end;

  delete from public.courses where code = 'IF101';
  get diagnostics n = row_count;
  rep := rep || format(E'8. Seeker menghapus IF101          : %s baris terhapus -> %s\n',
    n, case when n = 0 then 'DENIED (sesuai)' else 'GAGAL: RLS BOCOR' end);

  ------------------------------------------------------------------
  -- TEST 9: ADMIN
  ------------------------------------------------------------------
  perform set_config('request.jwt.claims',
    json_build_object('sub', adm_id, 'role', 'authenticated')::text, true);

  update public.courses set title = 'DIUBAH ADMIN' where code = 'IF101';
  get diagnostics n = row_count;
  rep := rep || format(E'9. Admin mengedit IF101 milik A   : %s baris berubah -> %s\n',
    n, case when n = 1 then 'ALLOWED (admin memang boleh)' else 'GAGAL' end);

  -- Tampilkan laporan lewat exception: otomatis membatalkan SEMUA perubahan
  raise exception E'\n===== HASIL SECURITY TEST =====\n%\n(Pesan merah ini NORMAL: transaksi sengaja dibatalkan agar data aslimu tidak berubah)', rep;
end;
$$;