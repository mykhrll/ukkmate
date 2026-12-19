# AI_HANDOFF.md — Panduan Konteks Proyek UKKMate untuk Asisten AI

Gunakan dokumen ini sebagai **konteks utama** setiap kali memulai sesi baru dengan asisten AI (Antigravity, Cline, Cursor, Claude, Copilot, dll.) agar asisten langsung memahami proyek, aturan wajib, status terakhir, dan tugas berikutnya.

---

## 1. Identitas & Gambaran Umum Proyek
- **Nama Proyek:** UKKMate — Aplikasi Simulasi CBT dan Bank Soal Uji Kompetensi Keahlian (UKK) untuk Siswa SMK (fokus awal jurusan **RPL** dan **TKJ**).
- **Mahasiswa / Pengembang:** Muhamad Khoirul Ramadhan (`2413025012`), Pendidikan Teknologi Informasi, Universitas Lampung.
- **Repositori Aktif:** `https://github.com/mykhrll/ukkmate` (branch `main`).
- **Web App Live (GitHub Pages):** `https://mykhrll.github.io/ukkmate/`.
- **Versi Saat Ini:** `v1.0.0+57` (`pubspec.yaml` & `lib/core/constants/app_version.dart`) — **DIKUNCI** (jangan ubah versi lagi kecuali diminta eksplisit oleh user).
- **Stack Teknologi:**
  - **Frontend:** Flutter / Dart (Android, iOS, & Web App PWA).
  - **Auth:** Firebase Authentication (Email/Password, Google Sign-In native) + resolusi login 10-digit NISN siswa & 18-digit NIP guru via RPC Supabase (`resolve_login_email`).
  - **Backend & Storage:** Supabase PostgreSQL + Row Level Security (RLS berbasis Firebase ID Token via Third-Party Auth) + Private Storage Buckets (`avatars`, `materials`, `assignments`).
  - **Offline-First & Cookies:** `OfflineSyncService` (`SharedPreferences` + antrean `pending_sync_queue` + skema Drift SQLite di `lib/core/database/`), `SessionCookieService` (`document.cookie` di Web + `SharedPreferences` di Android/iOS), dan `AutofillGroup`.
  - **Presensi CBT & Tema:** `qr_flutter`, `mobile_scanner: ^7.0.0`, dan `ThemeService` (`Ikuti Sistem`, `Terang`, `Gelap`).

---

## 2. Aturan Wajib Proyek (Baca `AGENTS.md`)
Setiap asisten AI **WAJIB** mematuhi `AGENTS.md`:
1. **Versi Dikunci:** Versi resmi proyek dikunci pada **`v1.0.0+57`** (Rilis Final UAS). Jangan mengubah versi lagi pada perubahan apa pun kecuali user secara eksplisit memerintahkannya.
2. **Dokumentasi sinkron:** Setiap ada perubahan fitur/perbaikan, update `README.md`, `AI_DECLARATION.md`, `pubspec.yaml`, dan `lib/core/constants/app_version.dart`.
3. **Validasi wajib sebelum selesai:** Jalankan `flutter analyze` (`No issues found!`) dan `flutter test` (semua tes lulus).
4. **Git & GitHub:** Buat commit deskriptif (`feat(v0.2.x): ...`, `fix(v0.2.x): ...`, `docs(v0.2.x): ...`) dan push ke `origin main`. **JANGAN pernah commit** `.env`, `outputs/` (laporan `.docx` lokal), atau file sementara Firebase CLI (`firebase.json`, `.firebase/`, `public/`).
5. **Keamanan:** Jangan pernah menaruh API key rahasia / service-role key di kode Dart atau Git; gunakan `.env` (`EnvConfig`) dan GitHub Secrets.

---

## 3. Arsitektur File Penting
- `lib/core/config/env_config.dart` — Loader `.env` (`flutter_dotenv`).
- `lib/core/services/backend_config.dart` — Bridge Firebase Auth, Supabase, CRUD Guru/Siswa, RPC skor, dan sinkronisasi antrean.
- `lib/core/services/offline_sync_service.dart` — Cache lokal & antrean sinkronisasi offline.
- `lib/core/services/session_cookie_service.dart` (+ `_web.dart`, `_stub.dart`) — Session cookies & remember identifier lintas platform.
- `lib/core/theme/theme_service.dart`, `app_colors.dart`, `app_text_styles.dart` — Tema Terang/Gelap/Sistem & warna adaptif.
- `lib/features/auth/login_screen.dart` — Login terpadu (Email/NISN/NIP + Google Sign-In + `AutofillGroup`) & daftar siswa dengan pilihan jurusan (`RPL`/`TKJ`).
- `lib/features/guru/` — Portal Guru: `guru_dashboard_screen.dart`, `guru_daftar_asesi_screen.dart`, `guru_bank_soal_screen.dart`, `guru_presensi_scan_screen.dart`, `guru_pengaturan_screen.dart`.
- `supabase/migrations/` — 12+ file migration berurutan (`202611120001` s/d `202612190004`) & `supabase/functions/gemini-chat/index.ts`.
- `.github/workflows/` — `supabase_keepalive.yml` (anti auto-pause) & `deploy_web_pages.yml` (deploy Web App ke GitHub Pages).

---

## 4. Prompt Siap Salin Saat Berganti AI
Salin teks di bawah ini dan kirim sebagai pesan pertama ke AI baru:

> Saya sedang mengembangkan proyek Flutter **UKKMate** di workspace ini. Sebelum melakukan perubahan apa pun, baca `AGENTS.md`, `AI_HANDOFF.md`, `README.md`, dan `AI_DECLARATION.md` untuk memahami aturan wajib (versioning bertahap `0.2.z+build`, validasi `flutter analyze` & `flutter test`, update dokumentasi, commit deskriptif, dan push otomatis ke `origin main` tanpa menyentuh `.env` atau `outputs/`).
>
> Status terakhir proyek ada di versi **v0.3.3+46** (Pemeliharaan Pra-UAS Menuju v1.0.0): autentikasi Firebase + Supabase RLS, login NISN/NIP, penguncian jurusan & elemen materi/latihan (`RPL`/`TKJ`), Portal Guru CRUD penuh, Presensi QR Code CBT, Mode Gelap konsisten di seluruh layar & input pencarian, tombol notifikasi/kalender aktif, *Chat Guru Pendamping*, Chatbot Gemini Edge Function (`gemini-3.5-flash-lite`, thinking mode, lampiran, suara, riwayat), izin aplikasi (`AppPermissionService`) & keamanan Android Play Store (`allowBackup="false"`, `usesCleartextTraffic="false"`), Autofill + Session Cookies lintas platform, dan GitHub Pages Web App. (**Catatan:** Jangan naikkan ke `v1.0.0` sebelum user mengonfirmasi layak untuk UAS).
>
> Tugas yang ingin saya lanjutkan sekarang adalah: **[TULIS TUGAS / BUG / FITUR YANG INGIN DIKERJAKAN DI SINI]**.
