# PulihBunda

Aplikasi Flutter pendamping ibu pasca melahirkan dan suami sebagai pendamping.
Arsitektur: **Flutter + SQLCipher (SQLite terenkripsi) lokal + Supabase (PostgreSQL, Auth, PostgREST, Row Level Security)**, offline-first dengan sinkronisasi otomatis penuh.

## Fitur

- Login/daftar dengan email + kata sandi (Supabase Auth, konfirmasi email aktif), peran Ibu atau Suami.
- Lupa kata sandi lewat tautan email (deep link `pulihbunda://reset-password`), ubah kata sandi dari halaman Profil.
- Kunci aplikasi PIN (disimpan sebagai hash di secure storage) dengan opsi biometrik; aplikasi terkunci otomatis saat masuk background.
- Semua data pengguna disimpan lebih dulu di SQLite terenkripsi SQLCipher, lalu disinkronkan otomatis ke Supabase saat login, mulai aplikasi, kembali ke foreground, setelah aksi, dan tombol "Sinkronkan sekarang". Konflik diselesaikan last-write-wins berdasarkan `updated_at` UTC.
- Data tersinkron: profil (nama, peran, pengingat), bayi, jurnal mood, jadwal imunisasi beserta status, progres stimulasi, progres checklist suami, dan catatan milestone.
- Jadwal imunisasi dibuat dari tabel master `immunization_master` (bukan data dummy), semua status awal `belum`, dan pengingat notifikasi lokal H-1 pukul 09.00 waktu perangkat.
- Konten edukasi, stimulasi, dan checklist dibaca dari tabel master `articles`, `stimulation_items`, `checklist_items`, di-cache lokal untuk akses offline.
- Hapus akun permanen melalui RPC `delete_my_account()` (menghapus baris `auth.users` beserta seluruh data terkait), maupun keluar yang menghapus seluruh data lokal.
- `android:allowBackup="false"` agar data tidak ikut backup perangkat.

## Setup Supabase (wajib sebelum login)

Project Supabase: `https://iojesjrhhffgyexmtdta.supabase.co` (publishable key publik already default di `lib/core/supabase_config.dart`, bisa ditimpa lewat `--dart-define`).

1. Buka **Supabase Dashboard > SQL Editor > New query**.
2. Salin seluruh isi `supabase/schema.sql`, lalu **Run**. Skrip aman dijalankan ulang. Skrip membuat:
   - tabel data pengguna: `profiles`, `children`, `mood_entries`, `immunization_schedule`, `stimulation_progress`, `partner_checklist_progress`, `milestone_logs`;
   - tabel konten master: `immunization_master`, `articles`, `stimulation_items`, `checklist_items`;
   - RLS + policy (`user_id = auth.uid()` untuk data pengguna, `published = true` untuk konten master);
   - grant eksplisit untuk role `authenticated`;
   - fungsi `delete_my_account()`;
   - seed konten **DRAF** (`published = true`) agar bisa diuji end-to-end.
3. Buka **Authentication > URL Configuration**:
   - tambahkan `pulihbunda://reset-password` ke **Redirect URLs** (untuk reset kata sandi di aplikasi);
   - disarankan mengubah **Site URL** ke alamat yang valid (mis. `https://iojesjrhhffgyexmtdta.supabase.co`) agar tautan konfirmasi email tidak diarahkan ke `localhost`.
4. **Authentication > Providers > Email**: pastikan Email aktif dan **Confirm email** tetap ON.
5. Akun QA: daftar dari aplikasi, lalu buka **Authentication > Users** dan klik **Confirm** pada akun QA (atau buka tautan verifikasi di email). SMTP kustom dapat dipasang nanti.

Konten medis pada `schema.sql` hanya draf. **Wajib ditinjau tim medis** (Kemenkes/IDAI) sebelum rilis produksi; perbarui baris di tabel master lewat Table Editor/SQL Editor dan jaga `published = true`. Konten yang ditandai `published = false` tidak akan dikirim ke aplikasi.

## Cara menjalankan / build

```bash
flutter pub get
flutter run                       # emulator / HP terhubung
flutter test                      # unit test logika murni
flutter analyze
flutter build apk --release       # build/app/outputs/flutter-apk/app-release.apk
```

Override konfigurasi (opsional):

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_xxxx
```

Catatan Android:
- `MainActivity` memakai `FlutterFragmentActivity` (syarat `local_auth`), manifest memuat izin internet, notifikasi, boot, dan biometrik, serta receiver `flutter_local_notifications`.
- `compileSdk = 37` dan `desugaring 2.1.4` diperlukan oleh dependensi terbaru (AGP 9.3.1). Pastikan Android SDK Platform 37 terpasang.
- Build rilis masih memakai signing debug; ganti dengan keystore rilis untuk distribusi Play Store.

### GitHub Actions

Workflow `.github/workflows/build-apk.yml` membangun APK rilis. Tambahkan secret repositori (`SUPABASE_URL`, `SUPABASE_ANON_KEY`) bila ingin memakai nilai berbeda dari default.

## Struktur penting

- `lib/core/db.dart` — skema SQLite SQLCipher, kunci acak di secure storage, wipe data.
- `lib/core/secure_storage.dart` — sesi Supabase di secure storage.
- `lib/features/sync/sync_service.dart` — mesin sinkronisasi pull/push dan LWW.
- `lib/features/auth/auth_provider.dart` — Supabase Auth, sesi, profil, reset kata sandi, hapus akun.
- `lib/features/content/content_provider.dart` — konten master + progres stimulasi/checklist/milestone.
- `lib/core/notifications.dart` — penjadwalan pengingat imunisasi lokal.
- `lib/core/app_lock.dart` — PIN hash + biometrik.
- `supabase/schema.sql` — skema, RLS, grant, RPC hapus akun, seed draf.

## Batasan yang diketahui

- Belum ada panel admin di aplikasi; pengelolaan konten dan akun QA dilakukan lewat Supabase Dashboard.
- Tema gelap belum dibuat.
- Ikon memakai Material Icons; font kustom memakai font sistem.
- Pengujian end-to-end dua perangkat dengan data nyata memerlukan `schema.sql` dijalankan dan akun QA dikonfirmasi manual.
