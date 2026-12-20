-- PulihBunda - skema Supabase (PostgreSQL)
-- Jalankan seluruh file ini di Supabase Dashboard -> SQL Editor -> New query -> Run.
-- Aman dijalankan ulang (idempotent) untuk tabel, policy, dan seed.

-- ============================================================================
-- 1. Tabel data pengguna (dilindungi RLS: user hanya akses barisnya sendiri)
-- ============================================================================

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null default '',
  role text not null check (role in ('ibu', 'suami')),
  reminder_on boolean not null default true,
  updated_at timestamptz not null default now()
);

create table if not exists public.children (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  birth_date date not null,
  gender text not null check (gender in ('laki-laki', 'perempuan')),
  updated_at timestamptz not null default now()
);
create index if not exists children_user_id_idx on public.children(user_id);

create table if not exists public.mood_entries (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  tanggal date not null,
  mood_level text not null check (mood_level in ('sedih', 'cemas', 'biasa', 'baik', 'senang')),
  catatan text,
  updated_at timestamptz not null default now()
);
create index if not exists mood_entries_user_id_idx on public.mood_entries(user_id);

create table if not exists public.immunization_schedule (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  child_id uuid not null references public.children(id) on delete cascade,
  nama_imunisasi text not null,
  usia_rekomendasi integer not null,
  tanggal_jadwal date not null,
  status text not null default 'belum' check (status in ('belum', 'menunggu', 'sudah')),
  tanggal_diberikan date,
  tempat text,
  sumber_rujukan text not null default '',
  updated_at timestamptz not null default now()
);
create index if not exists immunization_schedule_user_id_idx on public.immunization_schedule(user_id);
create index if not exists immunization_schedule_child_id_idx on public.immunization_schedule(child_id);

create table if not exists public.stimulation_progress (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  child_id uuid not null references public.children(id) on delete cascade,
  item_id text not null,
  age_group text not null,
  done boolean not null default false,
  updated_at timestamptz not null default now(),
  unique (child_id, item_id)
);
create index if not exists stimulation_progress_user_id_idx on public.stimulation_progress(user_id);

create table if not exists public.partner_checklist_progress (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  item_id text not null,
  done boolean not null default false,
  updated_at timestamptz not null default now(),
  unique (user_id, item_id)
);
create index if not exists partner_checklist_progress_user_id_idx on public.partner_checklist_progress(user_id);

create table if not exists public.milestone_logs (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  child_id uuid not null references public.children(id) on delete cascade,
  age_group text not null,
  summary text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists milestone_logs_user_id_idx on public.milestone_logs(user_id);

-- ============================================================================
-- 2. Tabel konten master (dibaca user login yang published, ditulis admin
--    lewat Supabase Table Editor / SQL Editor sebagai service role)
-- ============================================================================

create table if not exists public.immunization_master (
  id text primary key,
  nama_imunisasi text not null,
  usia_rekomendasi integer not null,
  urutan integer not null default 0,
  sumber_rujukan text not null default '',
  published boolean not null default false
);

create table if not exists public.articles (
  id text primary key,
  category text not null,
  title text not null,
  subtitle text not null,
  icon text not null,
  alert_text text not null,
  sections jsonb not null default '[]'::jsonb,
  sort_order integer not null default 0,
  published boolean not null default false
);

create table if not exists public.stimulation_items (
  id text primary key,
  age_group text not null,
  title text not null,
  icon text not null,
  sort_order integer not null default 0,
  published boolean not null default false
);

create table if not exists public.checklist_items (
  id text primary key,
  section text not null check (section in ('fussy_baby', 'support_daily')),
  title text not null,
  sort_order integer not null default 0,
  published boolean not null default false
);

-- ============================================================================
-- 3. Row Level Security
-- ============================================================================

alter table public.profiles enable row level security;
alter table public.children enable row level security;
alter table public.mood_entries enable row level security;
alter table public.immunization_schedule enable row level security;
alter table public.stimulation_progress enable row level security;
alter table public.partner_checklist_progress enable row level security;
alter table public.milestone_logs enable row level security;
alter table public.immunization_master enable row level security;
alter table public.articles enable row level security;
alter table public.stimulation_items enable row level security;
alter table public.checklist_items enable row level security;

-- profiles: id = auth.uid()
drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_own on public.profiles
  for select to authenticated using (id = auth.uid());
drop policy if exists profiles_insert_own on public.profiles;
create policy profiles_insert_own on public.profiles
  for insert to authenticated with check (id = auth.uid());
drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- Tabel milik user: user_id = auth.uid()
drop policy if exists children_own on public.children;
create policy children_own on public.children
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists mood_entries_own on public.mood_entries;
create policy mood_entries_own on public.mood_entries
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists immunization_schedule_own on public.immunization_schedule;
create policy immunization_schedule_own on public.immunization_schedule
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists stimulation_progress_own on public.stimulation_progress;
create policy stimulation_progress_own on public.stimulation_progress
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists partner_checklist_progress_own on public.partner_checklist_progress;
create policy partner_checklist_progress_own on public.partner_checklist_progress
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists milestone_logs_own on public.milestone_logs;
create policy milestone_logs_own on public.milestone_logs
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Konten master: hanya baca untuk user login, hanya yang published
drop policy if exists immunization_master_read on public.immunization_master;
create policy immunization_master_read on public.immunization_master
  for select to authenticated using (published = true);

drop policy if exists articles_read on public.articles;
create policy articles_read on public.articles
  for select to authenticated using (published = true);

drop policy if exists stimulation_items_read on public.stimulation_items;
create policy stimulation_items_read on public.stimulation_items
  for select to authenticated using (published = true);

drop policy if exists checklist_items_read on public.checklist_items;
create policy checklist_items_read on public.checklist_items
  for select to authenticated using (published = true);

-- ============================================================================
-- 4. Hak akses API (hanya tabel yang perlu; anon tidak diberi akses tabel)
-- ============================================================================

revoke all on all tables in schema public from anon;
revoke all on all tables in schema public from authenticated;

grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on public.children to authenticated;
grant select, insert, update, delete on public.mood_entries to authenticated;
grant select, insert, update, delete on public.immunization_schedule to authenticated;
grant select, insert, update, delete on public.stimulation_progress to authenticated;
grant select, insert, update, delete on public.partner_checklist_progress to authenticated;
grant select, insert, update on public.milestone_logs to authenticated;
grant select on public.immunization_master to authenticated;
grant select on public.articles to authenticated;
grant select on public.stimulation_items to authenticated;
grant select on public.checklist_items to authenticated;

-- ============================================================================
-- 5. Hapus akun sendiri (dipanggil dari aplikasi: rpc('delete_my_account'))
-- ============================================================================

create or replace function public.delete_my_account()
returns void
language sql
security definer
set search_path = public
as $$
  delete from auth.users where id = auth.uid();
$$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- ============================================================================
-- 6. Seed konten DRAF (published = true agar bisa diuji end-to-end).
--    WAJIB ditinjau tim medis sebelum rilis produksi.
-- ============================================================================

insert into public.immunization_master (id, nama_imunisasi, usia_rekomendasi, urutan, sumber_rujukan, published) values
  ('im-hb0', 'HB-0', 0, 1, 'Kemenkes / IDAI (draf, perlu ditinjau tim)', true),
  ('im-bcg', 'BCG', 1, 2, 'Kemenkes / IDAI (draf, perlu ditinjau tim)', true),
  ('im-polio1', 'Polio 1', 1, 3, 'Kemenkes / IDAI (draf, perlu ditinjau tim)', true),
  ('im-dpt1', 'DPT-HB-Hib 1', 2, 4, 'Kemenkes / IDAI (draf, perlu ditinjau tim)', true),
  ('im-polio2', 'Polio 2', 2, 5, 'Kemenkes / IDAI (draf, perlu ditinjau tim)', true),
  ('im-dpt2', 'DPT-HB-Hib 2', 3, 6, 'Kemenkes / IDAI (draf, perlu ditinjau tim)', true),
  ('im-polio3', 'Polio 3', 3, 7, 'Kemenkes / IDAI (draf, perlu ditinjau tim)', true),
  ('im-dpt3', 'DPT-HB-Hib 3', 4, 8, 'Kemenkes / IDAI (draf, perlu ditinjau tim)', true),
  ('im-polio4', 'Polio 4', 4, 9, 'Kemenkes / IDAI (draf, perlu ditinjau tim)', true),
  ('im-ipv', 'IPV', 4, 10, 'Kemenkes / IDAI (draf, perlu ditinjau tim)', true),
  ('im-mr1', 'MR 1', 9, 11, 'Kemenkes / IDAI (draf, perlu ditinjau tim)', true),
  ('im-dpt4', 'DPT-HB-Hib 4', 18, 12, 'Kemenkes / IDAI (draf, perlu ditinjau tim)', true),
  ('im-mr2', 'MR 2', 18, 13, 'Kemenkes / IDAI (draf, perlu ditinjau tim)', true)
on conflict (id) do nothing;

insert into public.articles (id, category, title, subtitle, icon, alert_text, sections, sort_order, published) values
  ('baby_blues', 'baby_blues', 'Mengenal baby blues', 'Perubahan emosi setelah melahirkan', 'favorite',
   'Jika rasa sedih berlangsung lebih dari dua minggu, atau muncul pikiran menyakiti diri atau bayi, segera hubungi bidan/dokter.',
   '[{"heading":"Apa itu","points":["Perubahan hormon setelah melahirkan dapat membuat emosi naik turun.","Merasa mudah menangis atau cemas cukup sering dialami ibu baru."]},{"heading":"Yang bisa membantu","points":["Istirahat saat bayi tidur dan minta bantuan pasangan atau keluarga.","Ceritakan perasaan Bunda kepada orang yang dipercaya."]}]'::jsonb,
   1, true),
  ('menyusui', 'menyusui', 'Dasar-dasar menyusui', 'Posisi dan tanda bayi kenyang', 'water_drop',
   'Jika payudara nyeri hebat, bengkak disertai demam, atau bayi sulit menyusu, hubungi bidan/dokter.',
   '[{"heading":"Mulai dengan nyaman","points":["Cari posisi duduk yang nyaman dan topang punggung.","Susui bayi saat muncul tanda lapar, tidak harus menunggu menangis."]},{"heading":"Perhatikan","points":["Pastikan mulut bayi menempel dengan baik pada payudara.","Minum air putih yang cukup selama menyusui."]}]'::jsonb,
   2, true),
  ('mpasi', 'mpasi', 'Mengenal MPASI', 'Persiapan makanan pendamping ASI', 'restaurant',
   'Jika bayi muncul ruam, sesak, atau bengkak setelah makan, hentikan dan segera hubungi bidan/dokter.',
   '[{"heading":"Kapan mulai","points":["MPASI umumnya mulai sekitar usia 6 bulan.","Pastikan bayi menunjukkan tanda siap, misalnya dapat duduk dengan topangan."]},{"heading":"Tips","points":["Kenalkan satu jenis makanan baru dalam satu waktu.","Jaga kebersihan alat makan bayi."]}]'::jsonb,
   3, true),
  ('pemulihan', 'pemulihan', 'Pemulihan pasca melahirkan', 'Istirahat dan kontrol rutin', 'monitor_heart',
   'Segera hubungi bidan/dokter jika demam, perdarahan banyak, atau nyeri yang makin berat.',
   '[{"heading":"Istirahat","points":["Beri waktu tubuh untuk pulih dan hindari aktivitas berat.","Makan teratur dan cukup minum."]},{"heading":"Kontrol","points":["Datang ke jadwal kontrol sesuai anjuran bidan/dokter.","Catat keluhan agar mudah disampaikan saat kontrol."]}]'::jsonb,
   4, true)
on conflict (id) do nothing;

insert into public.stimulation_items (id, age_group, title, icon, sort_order, published) values
  ('stim-0-1-1', '0-1 bulan', 'Tatap wajah bayi sambil berbicara pelan', 'visibility', 1, true),
  ('stim-0-1-2', '0-1 bulan', 'Dekap dan sentuh bayi dengan lembut', 'child_care', 2, true),
  ('stim-0-1-3', '0-1 bulan', 'Perdengarkan suara atau nyanyian lembut', 'music_note', 3, true),
  ('stim-0-1-4', '0-1 bulan', 'Tunjukkan benda kontras di depan mata bayi', 'back_hand', 4, true),
  ('stim-2-3-1', '2-3 bulan', 'Ajak bayi tersenyum dan berbalas suara', 'visibility', 1, true),
  ('stim-2-3-2', '2-3 bulan', 'Latih tengkurap sebentar saat bayi terjaga dan diawasi', 'child_care', 2, true),
  ('stim-2-3-3', '2-3 bulan', 'Dengarkan musik atau cerita sederhana', 'music_note', 3, true),
  ('stim-2-3-4', '2-3 bulan', 'Beri mainan yang mudah digenggam', 'back_hand', 4, true),
  ('stim-4-6-1', '4-6 bulan', 'Letakkan mainan agar bayi berusaha meraih', 'visibility', 1, true),
  ('stim-4-6-2', '4-6 bulan', 'Ajak bermain cilukba', 'child_care', 2, true),
  ('stim-4-6-3', '4-6 bulan', 'Tirukan suara yang bayi buat', 'music_note', 3, true),
  ('stim-4-6-4', '4-6 bulan', 'Biarkan bayi meraba berbagai tekstur aman', 'back_hand', 4, true)
on conflict (id) do nothing;

insert into public.checklist_items (id, section, title, sort_order, published) values
  ('fussy-1', 'fussy_baby', 'Cek popok, apakah basah atau kotor', 1, true),
  ('fussy-2', 'fussy_baby', 'Apakah bayi lapar? Cek jadwal menyusu', 2, true),
  ('fussy-3', 'fussy_baby', 'Cek suhu badan bayi dengan lembut', 3, true),
  ('fussy-4', 'fussy_baby', 'Gendong atau bedong dengan nyaman', 4, true),
  ('fussy-5', 'fussy_baby', 'Bantu sendawa setelah menyusu', 5, true),
  ('fussy-6', 'fussy_baby', 'Redupkan lampu dan kurangi suara', 6, true),
  ('support-1', 'support_daily', 'Tanyakan kabar Bunda dan dengarkan tanpa menghakimi', 1, true),
  ('support-2', 'support_daily', 'Ambil alih satu tugas rumah hari ini', 2, true),
  ('support-3', 'support_daily', 'Beri waktu Bunda beristirahat tanpa gangguan', 3, true),
  ('support-4', 'support_daily', 'Temani saat kontrol ke bidan/dokter', 4, true)
on conflict (id) do nothing;
