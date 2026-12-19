<p align="center">
  <img src="assets/logo.jpeg" width="120" alt="UKKMate Logo" />
</p>

# UKKMate: Aplikasi Simulasi dan Bank Soal Uji Kompetensi Keahlian untuk Siswa SMK

> **Mobile Programming**  
> **Nama:** Muhamad Khoirul Ramadhan  
> **NPM:** 2413025012  
> **Program Studi:** Pendidikan Teknologi Informasi  
> **Versi Aplikasi:** v1.0.0+57 *(Rilis Final UAS — versi dikunci)*
> **Tautan Repositori:** https://github.com/mykhrll/ukkmate  

---

## 📌 Ringkasan Aplikasi
**UKKMate** adalah aplikasi mobile berbasis Flutter untuk membantu siswa SMK berlatih menghadapi Uji Kompetensi Keahlian (UKK). Aplikasi ini memiliki layar latihan, materi, tugas, simulasi CBT, profil siswa, dan portal guru.

Firebase Auth menangani akun; Supabase digunakan untuk data profil, materi, tugas, hasil ujian, dan penyimpanan berkas. Seluruh konfigurasi API key/URL client dipisahkan ke berkas `.env` (via `flutter_dotenv`, dengan templat `.env.example`) sehingga tidak lagi tertanam langsung di kode Dart. Mesin cache lokal dan antrean sinkronisasi (`OfflineSyncService`) menyimpan materi, tugas, profil, serta hasil ujian secara persisten di perangkat ketika jaringan terputus. Otomatisasi *keep-alive* GitHub Actions disediakan untuk mencegah proyek Supabase Free Tier terkena auto-pause setelah 7 hari tanpa aktivitas. Mockup pada galeri merupakan dokumentasi antarmuka awal.

---

## 📱 Galeri Mockup & Tampilan Antarmuka (UI Showcase)

Berikut adalah dokumentasi tangkapan layar antarmuka pengguna (*user interface*) aplikasi **UKKMate** yang dirancang dengan estetika modern, konsistensi palet warna kejuruan, tipografi Google Fonts Inter, dan pengalaman pengguna (*user experience*) yang intuitif:

### 1. Autentikasi & Alur Masuk Pengguna
| Splash Screen Minimalis | Portal Login Terpadu (NISN & NIP) | Pendaftaran Akun Siswa Baru |
| :---: | :---: | :---: |
| <img src="assets/UKKMate%20-%20Minimalist%20Splash%20Screen.png" width="225" alt="Splash Screen" /> | <img src="assets/UKKMate%20-%20Login%20Terpadu%20(NISN%20&%20NIP).png" width="225" alt="Login Terpadu" /> | <img src="assets/UKKMate%20-%20Daftar%20Akun%20Siswa%20Baru.png" width="225" alt="Daftar Akun Baru" /> |
| *Animasi Splash Screen & Branding* | *Pilihan Masuk Siswa/Guru & Google Auth* | *Registrasi dengan Konfirmasi Password* |

### 2. Dashboard Siswa & Sumber Pembelajaran Kejuruan
| Dashboard Utama Siswa | Modul & Bank Soal Kejuruan | Materi & Video Tutorial | Panduan & Kisi-kisi BNSP |
| :---: | :---: | :---: | :---: |
| <img src="assets/UKKMate%20-%20Dashboard%20Utama%20Siswa.png" width="205" alt="Dashboard Utama Siswa" /> | <img src="assets/UKKMate%20-%20Bank%20Soal%20&%20Modul%20Kejuruan.png" width="205" alt="Bank Soal" /> | <img src="assets/UKKMate%20-%20Materi%20&%20Video%20Tutorial%20YouTube.png" width="205" alt="Video Tutorial" /> | <img src="assets/UKKMate%20-%20Panduan%20&%20Kisi-kisi%20UKK%20BNSP.png" width="205" alt="Kisi-kisi BNSP" /> |
| *Ringkasan Progres & Penanggalan WIB* | *Katalog Bank Soal Tiap Elemen* | *Integrasi Video Praktikum YouTube* | *Standar Kompetensi LSP-P1 SMK* |

### 3. Simulasi CBT, Latihan Mandiri & Evaluasi Nilai
| Latihan Soal & Pembahasan | Simulasi Ujian CBT | Hasil Ujian & Status Kompeten | Jadwal Agenda Simulasi |
| :---: | :---: | :---: | :---: |
| <img src="assets/UKKMate%20-%20Latihan%20Soal%20&%20Pembahasan.png" width="205" alt="Latihan Soal" /> | <img src="assets/UKKMate%20-%20Simulasi%20Ujian%20CBT.png" width="205" alt="Simulasi CBT" /> | <img src="assets/UKKMate%20-%20Hasil%20Simulasi%20&%20Status%20Kompeten.png" width="205" alt="Hasil Simulasi" /> | <img src="assets/UKKMate%20-%20Jadwal%20&%20Agenda%20Simulasi%20UKK.png" width="205" alt="Jadwal Agenda" /> |
| *Latihan Soal dengan Pembahasan* | *Ujian CBT dengan Proteksi Anti-Cheat* | *Capaian Nilai & Rekomendasi* | *Kalender Agenda Pelaksanaan Ujian* |

### 4. Riwayat Progres, Profil & Arsitektur Offline-First
| Riwayat & Analitik Capaian | Profil Siswa & Validasi NISN | Pengaturan Akun & Sistem | Sinkronisasi Offline-First |
| :---: | :---: | :---: | :---: |
| <img src="assets/UKKMate%20-%20Riwayat%20&%20Analitik%20Progres.png" width="205" alt="Riwayat & Analitik" /> | <img src="assets/UKKMate%20-%20Profil%20Pengguna%20&%20Validasi%20NISN.png" width="205" alt="Profil Pengguna" /> | <img src="assets/UKKMate%20-%20Pengaturan%20Akun%20&%20Sistem.png" width="205" alt="Pengaturan Akun" /> | <img src="assets/UKKMate%20-%20Status%20Sinkronisasi%20Offline-First.png" width="205" alt="Status Sinkronisasi" /> |
| *Statistik Skor & Riwayat Ujian* | *Biodata Siswa & Tutorial Ulang* | *Manajemen Keamanan & Preferensi* | *Antrean Sinkronisasi Cloud Supabase* |

### 5. Portal Khusus Guru Pendamping & Penguji
| Dashboard Guru Pendamping | Manajemen Kelas & Asesi | Distribusi Bank Soal Guru | Pengaturan Guru & Integrasi |
| :---: | :---: | :---: | :---: |
| <img src="assets/UKKMate%20-%20Dashboard%20Guru%20&%20Pantauan%20Siswa.png" width="205" alt="Dashboard Guru" /> | <img src="assets/UKKMate%20-%20Manajemen%20Kelas%20&%20Siswa%20Binaan%20Guru.png" width="205" alt="Manajemen Kelas" /> | <img src="assets/UKKMate%20-%20Kelola%20Bank%20Soal%20&%20Distribusi%20Ujian.png" width="205" alt="Kelola Bank Soal" /> | <img src="assets/UKKMate%20-%20Pengaturan%20Guru%20&%20Integrasi%20Lab.png" width="205" alt="Pengaturan Guru" /> |
| *Pantauan Keaktifan & Capaian Kelas* | *Verifikasi Asesi & Rombel Binaan* | *Manajemen Paket Ujian CBT* | *Status Koneksi Supabase & Keamanan* |

---

## 🚀 Fitur Utama (Pembaruan v0.1.5 s/d v0.2.30)

1. **Splash Screen Animasi Kode Murni (v0.2.14 — Diperbarui di Minggu ke-8):**
   - Mengganti pemutar video MP4 (`video_player`) dengan animasi Flutter murni berbasis `AnimationController` dan `CurvedAnimation` (`ScaleTransition`, `FadeTransition`, `SlideTransition`, dan *progress bar* halus berdurasi ~2.3 detik).
   - Lebih ringan, bebas *frame drop*/kendala decoder di perangkat maupun web, serta memangkas ukuran paket aplikasi karena aset `splash-screen.mp4` tidak lagi dibundel.



2. **Panduan & Tutorial Aplikasi (Onboarding Walkthrough):**
   - Ditampilkan otomatis saat pertama kali pengguna menginstal dan membuka aplikasi (tersimpan via `SharedPreferences`).
   - Panduan visual 4 langkah: Pengenalan UKKMate, Simulasi CBT Digital, Asisten AI Pintar, dan Portal Guru Pendamping.
   - Dapat diakses kembali sewaktu-waktu melalui menu pengaturan profil siswa maupun pengaturan guru.

3. **Keamanan & Autentikasi Pengguna:**
   - **Konfirmasi Kata Sandi (2x Input):** Form pendaftaran siswa baru mewajibkan konfirmasi kata sandi dengan validasi kecocokan karakter secara *real-time* dan syarat minimal 8 karakter.
   - **Autentikasi Akun Google:** Aplikasi memakai `google_sign_in` native dan Firebase Auth. Pemilihan akun dan login langsung di APK belum diverifikasi pada perangkat; aktifkan Google provider dan daftarkan SHA-1 Android terlebih dahulu.
   - **Lupa Kata Sandi Interaktif:** Pengguna dapat menekan tautan *Lupa Kata Sandi?* untuk mengirimkan tautan reset kata sandi langsung ke email terdaftar Dapodik.

4. **Portal Guru Pendamping (Teacher Portal) Terarah:**
   - Saat masuk ke akun Guru Pendamping, aplikasi secara default langsung membuka menu **Kelas** (`initialIndex: 0` - `GuruDaftarAsesiScreen`) agar guru dapat langsung memverifikasi peserta dan rombel binaan.
   - Deteksi otomatis peran pengguna berdasarkan 18 digit NIP resmi.

5. **Pengaturan Guru Lengkap (Teacher Settings):**
   - Kartu profil guru berstatus asesor terverifikasi.
   - Kartu status sinkronisasi database cloud (Supabase Database & Firebase Messaging).
   - Pengaturan ujian CBT: Acak urutan butir soal, acak opsi pilihan jawaban (A–E), dan kontrol deteksi anti-kecurangan (*anti-cheat screen exit*).
   - Dialog konfirmasi keluar akun yang aman.

6. **Chatbot Bantuan Berbasis Aturan (Belum memakai LLM):**
   - Tombol melayang (`FloatingChatButton`) kini langsung membuka halaman percakapan interaktif **UKKMate AI Assistant** (`ChatBotScreen`).
   - Dilengkapi *quick prompts* seputar kisi-kisi UKK RPL, query database SQL, strategi manajemen waktu CBT, dan petunjuk sinkronisasi Dapodik.
   - Respons saat ini berasal dari aturan/kata kunci lokal; belum memanggil model AI/LLM atau backend. Label *Online* pada UI bukan status koneksi layanan AI.

7. **Penanggalan Dinamis & Waktu Nyata (WIB):**
   - Menghilangkan tahun hardcoded (seperti 2024), digantikan dengan penanggalan dinamis berbasis waktu lokal HP (WIB).
   - Tahun ajaran akademik dihitung otomatis (misal `2026/2027`).
   - Banner beranda menampilkan tanggal lengkap bahasa Indonesia (contoh: *Sabtu, 24 Oktober 2026 • WIB*).

8. **Pembersihan Data Demo & Kesiapan Backend Database:**
   - Menghapus badge statis yang tidak sesuai kebutuhan (seperti banner Pusdatin/BNSP non-fungsional).
   - Dibuat kelas arsitektur `BackendConfig` sebagai jembatan kontrak API untuk integrasi live database **Supabase** dan **Firebase**.

9. **Keamanan Ujian CBT:**
   - Pencegahan tangkapan layar (*anti-screenshot*) dan perekaman layar via platform channel `FLAG_SECURE`.
   - Pencegahan seleksi teks dan penyalinan soal (*anti-copy*) melalui `SelectionContainer.disabled`.

10. **Optimasi Kompilasi Android Release (v0.1.6):**
    - Konfigurasi Gradle Android diperbarui dengan `kotlin.incremental=false` pada `gradle.properties` untuk mencegah kendala *file locking incremental cache* pada sistem operasi Windows.
    - Penyesuaian batas minimum SDK Android menjadi `minSdk = 21` pada `build.gradle.kts` demi kompatibilitas stabil modul pemutar video.
    - Seluruh proses kompilasi `flutter build apk --release` terverifikasi sukses 100% menghasilkan `app-release.apk` (54.2 MB).

11. **Galeri Dokumentasi Visual UI Mockup (v0.1.7):**
    - Integrasi lengkap 19 tangkapan layar mockup visual pada dokumentasi repositori GitHub (`README.md`).
    - Penyajian terstruktur mencakup seluruh alur: Autentikasi, Dashboard Siswa, Simulasi CBT, Hasil Penilaian, Riwayat Analitik, Profil Biodata, hingga Portal Guru Pendamping & Penguji Asesor.

12. **Dukungan Debug Web Browser Chrome (v0.1.9):**
    - Mengatasi masalah *stuck* splash screen di Chrome dengan inisialisasi timer independen dan penanganan batas waktu (*timeout*) decoding video.
    - Menyesuaikan *Autoplay Policy* browser Google Chrome dengan otomatisasi pembisuan audio (`setVolume(0.0)`) saat dijalankan di platform web.
    - Mencegah tampilan layar terbelah putih di browser melalui styling CSS `background-color: #0F1523` pada `web/index.html`.
    - Menyediakan *Mobile-Optimized Preview Frame* terpusat (`maxWidth: 480`) di desktop browser agar layout mobile dapat di-debug dengan proporsional dan nyaman.

13. **Resolusi Cross-Drive Path Gradle di Windows (v0.2.1):**
    - Memperbaiki galat `this and base files have different roots` pada Gradle saat proyek berada di drive berbeda (Drive D:) dari cache paket Pub (`C:\Users\...\AppData\Local\Pub\Cache`).
    - Memperbarui `android/build.gradle.kts` dengan validasi kecocokan drive root sebelum mengubah `buildDirectory` subproyek plugin pihak ketiga.
    - Menjamin kelancaran inspeksi ekstensi IDE Gradle for Java serta kompilasi APK debug/release secara mulus tanpa kegagalan task.

14. **Resolusi Notifikasi Java Language Server IDE (v0.2.2):**
    - Mendaftarkan deklarasi plugin `com.android.library` secara eksplisit pada `android/settings.gradle.kts` agar seluruh modul plugin Android mengenali versi AGP yang seragam.
    - Mengonfigurasi `.vscode/settings.json` dengan isolasi `java.import.gradle.enabled: false` untuk mencegah Language Server Red Hat Java mengimpor subproyek plugin Flutter sebagai root project Java independen.
    - Menghilangkan seluruh pop-up peringatan merah 'Source: Java' di IDE.

15. **Panduan Dasar Interaktif Popup Menu Pasca-Login (v0.2.3):**
    - Mengganti alur onboarding slide layar penuh sebelum login menjadi **Tur Interaktif Berbasis Popup Menu (Coach Mark / Spotlight)** yang muncul saat pengguna pertama kali berhasil masuk (*post-login* / *signup*).
    - Menampilkan kartu pop-up terarah dengan panah penunjuk (*pointer arrow*) ke masing-masing menu utama (Beranda, Latihan, Riwayat, Profil, dan AI Assistant) disertai penjelasan fungsi dasar yang ringkas, padat, dan esensial.
    - Dilengkapi kontrol langkah (*Kembali*, *Lanjut*, *Lewati*, *Mulai Jelajahi*), transisi pergantian tab otomatis secara *real-time*, dan opsi membuka kembali tur kapan saja dari menu Profil Siswa maupun Pengaturan Guru.
    - Splash screen kini langsung mengarahkan pengguna ke portal masuk (`LoginScreen`) secara mulus tanpa interupsi.

16. **Antarmuka Khusus Latihan Mandiri & Desain Sub-Menu Terpadu (v0.2.4):**
    - Memisahkan alur kartu grid *Latihan Mandiri* di dashboard siswa dari navigasi tab bar bawah, menggantikannya dengan halaman mandiri tersendiri (`LatihanMandiriScreen`).
    - Menyelaraskan tata letak header sub-menu dengan modul lainnya (`TugasScreen` & `MateriScreen`), dilengkapi tombol kembali (`arrow_back`), logo resmi UKKMate, judul sub-menu `UKKMATE CBT`, indikator status *Tersinkron*, dan foto profil asesi.
    - Dilengkapi fitur pendukung belajar mandiri: kartu target harian siswa, pemilihan 3 mode latihan (Drill Kilat, Studi Kasus, Uji Waktu), filter chip kategori kompetensi interaktif, daftar paket soal studi kasus terarah, serta kartu tips belajar sukses UKK.

17. **Rangkaian Progres Minggu ke-7 (v0.2.5–v0.2.11):**
    - **v0.2.5–v0.2.6:** Menyiapkan Firebase lintas platform dan konfigurasi Google Sign-In/OAuth.
    - **v0.2.7–v0.2.8:** Menambahkan konfigurasi Supabase lalu menghubungkan autentikasi dan data aplikasi ke Supabase.
    - **v0.2.9:** Mengaudit riwayat kredensial dan memperketat aturan pengabaian berkas lokal/rahasia.
    - **v0.2.10:** Mengalihkan Google Sign-In ke Firebase Auth native dan menyediakan Firebase ID token untuk Supabase Third-Party Auth/RLS.
    - **v0.2.11+23:** Mencatat evaluasi kesiapan serta meluruskan status *offline-first* dan chatbot pada dokumentasi.
    - `flutter analyze` bersih, 3 widget test lulus, dan APK debug berhasil dibangun. Login native di perangkat serta migration/backend live belum diverifikasi.

18. **Catatan Kesiapan Minggu ke-7 (v0.2.11):**
    - Pembaruan ini merapikan catatan proyek dan mengoreksi klaim *offline-first* serta chatbot agar sesuai implementasi saat ini.
    - Perhitungan hasil ujian, otorisasi guru lintas kelas, cache offline persisten, dan chatbot LLM tetap menjadi pekerjaan lanjutan.

19. **Perbaikan Jalur Daftar dan Login (v0.2.12):**
    - Mendaftarkan SHA-1 debug Android yang cocok ke Firebase dan menyegarkan `google-services.json` agar Google Sign-In tidak lagi memakai fingerprint lama.
    - Menerapkan migration profil dan Firebase Auth bridge pada proyek Supabase yang dipakai aplikasi.
    - Memperjelas pesan saat Firebase menerima akun tetapi Supabase menolak token/profil. Integrasi Firebase Third-Party Auth pada Dashboard Supabase tetap harus aktif agar akses data berhasil.

20. **Konfigurasi `.env`, Perbaikan RLS, Skor Ujian Tepercaya, & Offline Sync Nyata (v0.2.13+25 — Minggu ke-8):**
    - Memindahkan seluruh konfigurasi/API key Firebase & Supabase client dari kode Dart ke berkas `.env` (`flutter_dotenv` + `EnvConfig`) dengan templat `.env.example`.
    - Menambahkan workflow `.github/workflows/supabase_keepalive.yml` untuk ping berkala tiap 3 hari guna mencegah Supabase Free Tier auto-pause setelah 7 hari idle.
    - Menambahkan migration `202611270001_week8_exam_results_and_tasks_fix.sql`: memperbaiki policy RLS `tasks` agar siswa dapat memperbarui status ke `'pending'`, `'in_progress'`, dan `'completed'`, membuka RLS baca `exam_results` milik sendiri, serta membuat RPC `submit_exam_result` untuk menghitung skor akhir dan status kelulusan di sisi server.
    - Mengimplementasikan `OfflineSyncService` berbasis `SharedPreferences` untuk cache persisten (profil, materi, tugas, hasil ujian) dan antrean sinkronisasi nyata pada `StatusSinkronisasiScreen`.
    - Menghubungkan `HomeScreen`, `ProfilSiswaScreen` (edit nama/NISN + ubah sandi), `ExamSessionScreen`, `ExamResultScreen` (pembahasan soal), `RiwayatScreen`, serta filter interaktif pada `TugasScreen` dan `MateriScreen` ke data nyata.

21. **Katalog Bank Soal `exam_packages` & `questions`, Statistik Dinamis, & Latihan Interaktif (v0.2.15+27 — Minggu ke-9 Prioritas 1):**
    - Menambahkan migration `202612020001_week9_exam_packages_and_questions.sql` untuk tabel `exam_packages` dan `questions` beserta policy RLS dan data awal UKK RPL & TKJ.
    - Menambahkan cache offline paket soal dan butir soal pada `OfflineSyncService` & `BackendConfig` (`fetchExamPackages`, `fetchPackageQuestions`, `downloadPackageForOffline`) bersama modul bersama `UkkQuestionBank`.
    - Menghubungkan `StatsCard` dan `CompetencyCard` di `HomeScreen` ke hasil ujian aktual siswa (`fetchExamResults`).
    - Mengaktifkan pencarian, filter jurusan/status offline, pengunduhan paket offline pada `LatihanScreen` & `LatihanMandiriScreen`, serta navigasi soal penuh dengan pembahasan pada `LatihanSoalScreen`.

22. **Portal Guru Dinamis & Kebijakan RLS Lintas Kelas (v0.2.16+28 — Minggu ke-9 Prioritas 2):**
    - Menambahkan migration `202612020002_week9_guru_classes_and_rls.sql` untuk tabel `classes` dan `class_members`, kolom `users.class_name`, fungsi `security definer` `is_ukkmate_guru_or_admin()`, serta kebijakan RLS baca/kelola lintas kelas bagi guru & admin (`users`, `exam_results`, `exam_sessions`, `tasks`, `exam_packages`, `questions`).
    - Menambahkan `fetchGuruOverview()`, `assignTaskToStudent()`, dan `createExamPackage()` di `BackendConfig`.
    - Menghubungkan `GuruDashboardScreen`, `GuruDaftarAsesiScreen`, dan `GuruBankSoalScreen` ke data Supabase (dengan fallback lokal saat mode offline/demo), mengaktifkan filter kelas/status, pencarian siswa, ekspor rekap CSV ke clipboard, penugasan tugas praktikum siswa, pratinjau soal langsung, dan pembuatan paket bank soal baru tanpa tombol stub kosong.

23. **Infrastruktur Drift SQLite & Presensi QR Code CBT Lab (v0.2.17 – v0.2.18+30 — Minggu ke-9 Fase 2 & 3):**
    - Menambahkan skema database lokal Drift (`AppDatabase` & `Presensi` table) serta menyempurnakan `OfflineSyncService` agar tetap kompatibel lintas platform dan pengujian offline.
    - Menambahkan QR Code Presensi (`qr_flutter`) pada `ExamSessionScreen` siswa dan layar pemindai kamera `GuruPresensiScanScreen` (`mobile_scanner`) yang terhubung dari `GuruDashboardScreen`.
    - Menambahkan migration `202612080001_week9_presensi_qr.sql` (`exam_attendance` + RLS guru & siswa) serta `recordExamAttendance()`, `fetchExamAttendance()`, dan sinkronisasi antrean `record_attendance` di `BackendConfig`.

24. **Login NISN/NIP, Penguncian Jurusan Siswa (RPL/TKJ), & Auto-Sync (v0.2.19+31 — Minggu ke-9 Fase 4):**
    - Menambahkan migration `202612090001_week9_nisn_nip_major_auth.sql` untuk kolom `users.nip`, `users.major`, dan fungsi RPC `resolve_login_email(p_identifier text)` sehingga siswa dapat masuk memakai **10 digit NISN** dan guru memakai **18 digit NIP** (maupun email) yang terhubung ke Firebase Auth + Supabase.
    - Menambahkan pilihan **Kompetensi Keahlian (`RPL` / `TKJ`)** saat pendaftaran siswa dan `getLockedStudentMajor()` agar siswa TKJ hanya mengakses modul/bank soal TKJ dan siswa RPL hanya mengakses modul/bank soal RPL (`LatihanScreen`, `LatihanMandiriScreen`, `MateriScreen`).
    - Menambahkan pemicu `runAutoSyncIfNeeded()` saat aplikasi aktif/kembali dari latar belakang di `MainNavigation` untuk sinkronisasi antrean offline secara otomatis.

25. **Dukungan Lintas Platform Web App (Cookies), Android, iOS, & Perbaikan Warning Build (v0.2.20+32):**
    - Menambahkan `SessionCookieService` (conditional import `session_cookie_web.dart` via `package:web` `document.cookie` di Web serta `SharedPreferences` persisten di Android & iOS) yang otomatis menyimpan dan membersihkan sesi akun di `BackendConfig`.
    - Memperbarui manifest PWA `web/manifest.json`, menambahkan izin kamera/galeri iOS (`NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`) pada `ios/Runner/Info.plist`, menambahkan flag `--enable-native-access=ALL-UNNAMED` di `android/gradle.properties`, dan menaikkan `mobile_scanner` ke `^7.0.0`.

26. **Penyempurnaan Portal Guru, Pemilih Jurusan Profil, & Sinkronisasi Bank Soal (v0.2.21 – v0.2.22+34 — Minggu ke-9):**
    - Menambahkan pemilih **Kompetensi Keahlian (`RPL` / `TKJ`)** di `ProfilSiswaScreen` (`BackendConfig.updateProfile`) agar akun siswa lama dapat langsung memperbarui jurusannya.
    - Memperbaiki tautan *"Masuk dengan NIP di sini →"* di `LoginScreen` agar menuju form login terpadu (bukan *bypass* langsung ke Portal Guru), mengubah warna header Portal Guru menjadi `AppColors.primaryBlue`, menghubungkan `GuruPengaturanScreen` ke profil guru asli di Supabase, menyesuaikan fallback kelas siswa berdasarkan `major` (`XII TKJ 1` / `XII RPL 1`), serta memastikan `fetchExamPackages()` dan `fetchPackageQuestions()` menampilkan daftar kosong jika data di Supabase memang kosong.

27. **Portal Guru CRUD Penuh: Kelola Materi, Tambah Soal, Kelas Baru, & Unduh Tugas (v0.2.23+35 — Minggu ke-10):**
    - Menambahkan migration `202612090002_week10_guru_crud_and_storage.sql` untuk izin tulis/hapus guru pada `materials`, `exam_packages`, `questions`, `classes`, serta policy Storage upload `materials` dan baca/unduh `assignments` bagi guru.
    - Menambahkan `createClass()`, `assignStudentToClass()`, `createMaterial()`, `deleteMaterial()`, `addQuestionToPackage()`, `deleteExamPackage()`, dan `fetchStudentTasksForGuru()` pada `BackendConfig`.
    - Menambahkan fitur **Kelola Materi Kejuruan (RPL & TKJ)**, **Tambah Soal** pilihan ganda per paket, **Hapus Paket**, *empty state* bank soal, pembuatan **Kelas Baru**, pengaturan kelas/jurusan siswa, serta pratinjau/unduh berkas tugas siswa (`assignments`) pada Portal Guru.

28. **Tema Aplikasi (Terang/Gelap/Sistem) & Splash Screen Adaptif (v0.2.24 – v0.2.25+37 — Minggu ke-10):**
    - Menambahkan `ThemeService` (`SharedPreferences` + `ValueNotifier<ThemeMode>`) dan konfigurasi `darkTheme` serta `themeMode` pada `MaterialApp` (`main.dart`).
    - Memperbarui `SplashScreen` agar otomatis mengikuti tema terang (latar putih–biru muda) atau gelap (navy gelap), serta menambahkan menu **Tema Aplikasi (`Ikuti Sistem` / `Terang` / `Gelap`)** di `ProfileScreen` dan `GuruPengaturanScreen`.

29. **Mode Gelap Adaptif Menyeluruh, Perbaikan Kontras Input, Detail Google Sign-In, & Autofill Login (v0.2.26 – v0.2.27+39 — Minggu ke-10):**
    - Menambahkan helper warna adaptif (`AppColors.adaptiveBg`, `adaptiveCard`, `adaptiveSurface`, `adaptiveTextPrimary`, `adaptiveTextSecondary`, `adaptiveBorder`), memperbarui `CustomCard`, `darkTheme` di `main.dart`, serta layar siswa & Portal Guru agar mode gelap berfungsi penuh dan teks input selalu kontras.
    - Memperbaiki `_authErrorMessage()` pada `LoginScreen` agar menampilkan kode/detail error spesifik Google Sign-In, Firebase, dan Supabase.
    - Menambahkan `AutofillGroup` (`AutofillHints.username`/`email` & `password`), centang **Ingat Email / NISN / NIP di perangkat ini**, serta `saveLastLoginIdentifier()`/`getLastLoginIdentifier()` di `SessionCookieService` (cookie 30 hari di Web + `SharedPreferences` di Android & iOS).

30. **Deploy Web App ke GitHub Pages & Perbaikan Teks Mode Gelap (v0.2.28+40 — Minggu ke-10):**
    - Menambahkan workflow `.github/workflows/deploy_web_pages.yml` untuk membangun `flutter build web --release --base-href "/ukkmate/"` menggunakan GitHub Secrets dan men-deploy otomatis ke `https://mykhrll.github.io/ukkmate/`.
    - Menghapus warna statis `AppColors.textPrimary` dari `AppTextStyles` (`app_text_styles.dart`) serta memperbarui ikon `LoginScreen` ke `AppColors.adaptiveTextPrimary(context)` agar seluruh teks dan ikon terlihat jelas di Mode Gelap maupun Mode Terang.

31. **Finalisasi Sebelum UAS: Google Sign-In Web, Mode Gelap Menyeluruh, Kelola Soal, Upload PDF Materi, & Chatbot Kontekstual (v0.2.29+41 — Minggu ke-11 & 12):**
    - Menambahkan `signInWithPopup` pada `BackendConfig.signInWithGoogle()` untuk platform Web (`kIsWeb`), melengkapi dialog **Tentang UKKMate Guru** dan reset kata sandi NIP nyata di `GuruPengaturanScreen` (menghapus handler kosong terakhir).
    - Memperluas dukungan Mode Gelap adaptif (`AppColors.adaptiveBg` / `adaptiveCard` / `adaptiveBorder`) ke seluruh layar siswa & sub-menu (`TugasScreen`, `MateriScreen`, `LatihanMandiriScreen`, `LatihanSoalScreen`, `ExamSessionScreen`, `ExamResultScreen`, `StatusSinkronisasiScreen`, `ProfilSiswaScreen`, `BantuanScreen`, `ChatBotScreen`, `GuruPresensiScanScreen`, `GuruPengaturanScreen`) serta menambah ruang bawah agar tombol *Floating Chatbot* tidak menutupi konten.
    - Menambahkan dialog **Kelola Soal** (lihat & hapus butir soal per paket via `deleteQuestion()`) dan tombol **Unggah File PDF ke Supabase** (`uploadMaterialFile()`) pada `GuruBankSoalScreen`, serta menghubungkan `ChatBotScreen` dengan data profil, nilai CBT, dan tugas aktual siswa.

32. **Chatbot Gemini Backend, Lampiran File/Suara, Pemilih Jenis Kelamin, & Lookup NISN Sekolah (v0.2.30+42 — Minggu ke-11 & 12):**
    - Menambahkan Supabase Edge Function `supabase/functions/gemini-chat/index.ts` agar `GEMINI_API_KEY` disimpan aman di Supabase Secrets (tidak pernah tertanam di kode klien).
    - Memperbarui `ChatBotScreen` dengan pilihan model AI (`Gemini 2.5 Flash (Free)`, `Flash Lite`, `Pro`, `Gemini 3.0 Flash Preview`), mode penalaran (`Low` / `Medium` / `High`), riwayat obrolan persisten (tambah, ubah nama, hapus), lampiran foto/PDF/file (`file_picker`), dan input pesan suara (`speech_to_text`).
    - Menambahkan migration `202612170001_week12_gender_and_nisn_registry.sql` (`users.jenis_kelamin`, tabel `nisn_registry`, & RPC `lookup_nisn_registry`), pemilih **Jenis Kelamin (`L`/`P`)** di pendaftaran & `ProfilSiswaScreen`, pemetaan avatar otomatis `BackendConfig.defaultAvatarAsset()`, serta perbaikan kartu putih & kontras teks Mode Gelap yang tersisa.

33. **Dukungan Key `AQ.`, Fallback Kuota 429/404, & Model Aktif Gemini 3.5 (v0.3.0 – v0.3.2+45 — Minggu ke-11 & 12):**
    - Menaikkan versi minor ke `v0.3.x` sebagai tahap akhir menuju `v1.0.0` saat UAS.
    - Menambahkan dukungan endpoint Vertex AI Express (`aiplatform.googleapis.com`) untuk API key berawalan `AQ.`, fallback berantai saat kuota `429` / model usang `404`, auto-retry tanpa `thinkingConfig` saat `HTTP 400`, serta memperbarui daftar model aktif menjadi **`gemini-3.5-flash-lite`** (default Free), `gemini-3-flash-preview`, `gemini-3.5-flash`, dan `gemini-3.1-pro-preview`.
    - Menambahkan `UserAvatarBadge` untuk menyinkronkan avatar pojok berdasarkan `jenis_kelamin` di seluruh layar siswa & guru, serta memperbaiki Mode Gelap `MenuCard` dan `SettingsItem`.

34. **Pemeliharaan Pra-UAS, Penguncian Elemen Jurusan, & Keamanan Izin Android (v0.3.3 – v0.3.5+48 — Minggu UAS):**
    - Menyinkronkan Mode Gelap di seluruh layar siswa (`LatihanMandiriScreen`, `LatihanScreen`, `MateriScreen`, `TugasScreen`, `RiwayatScreen`, `BantuanScreen`, `StatusSinkronisasiScreen`, `ExamSessionScreen`, `LatihanSoalScreen`, `ProfilSiswaScreen`, `LoginScreen`), kotak panduan interaktif (`InteractiveTourOverlay`), serta Portal Guru (`GuruDashboardScreen`, `GuruDaftarAsesiScreen`, `GuruBankSoalScreen`, `GuruPresensiScanScreen`).
    - Mengunci elemen latihan/materi sesuai jurusan siswa (`RPL`/`TKJ`), mengganti *Live Chat Admin* menjadi **Chat Guru Pendamping**, mengaktifkan tombol notifikasi Beranda & kalender/pengingat Tugas, serta menambahkan `AppPermissionService` (`permission_handler`) dan flag keamanan `allowBackup="false"` / `usesCleartextTraffic="false"` di `AndroidManifest.xml`.

35. **Perbaikan Offline-First, Google Sign-In Android, & Jam Real-Time WIB (v0.3.6 – v0.3.7+50 — Minggu UAS):**
    - Menambahkan `serverClientId` (Web OAuth Client ID dari `google-services.json`) pada `GoogleSignIn` di `BackendConfig` agar login Google di Android mengembalikan ID token dengan benar.
    - Memperbaiki sinkronisasi profil & jurusan saat **mode offline** (`BackendConfig.getCurrentProfile()`, `getLockedStudentMajor()`, dan penanda `offline_packages_synced` di `OfflineSyncService`) agar nama akun, jurusan terkunci (`RPL`/`TKJ`), serta daftar paket kosong/terfilter tetap akurat saat offline.
    - Memperbarui `DateFormatter.getCurrentFullDateWithWib()` dan `HomeScreen` dengan timer real-time (`HH:mm:ss WIB`) yang responsif di dalam kartu biru, merapikan header `LatihanMandiriScreen` agar tidak melebihi batas layar, mengubah tombol Chatbot menjadi `DraggableFloatingChatButton` (bisa digeser & tidak keluar layar), menyinkronkan foto profil user + logo UKKMate di `ChatBotScreen`, serta menambahkan parser Markdown (`**bold**`, bullet `•`, `` `code` ``) agar tidak muncul tanda bintang mentah.

36. **Rilis Final UAS v1.0.0+57 (dari v0.4.0 – v0.4.5+56):**
    - Memperbaiki `OfflineSyncService.clearAll()` agar proses logout hanya menghapus cache `offline_*` tanpa mereset preferensi tema aplikasi, status tur panduan (`has_seen_menu_tour` / `has_seen_guru_menu_tour`), izin perangkat, maupun riwayat obrolan (reset ke default hanya terjadi saat aplikasi di-uninstall/install ulang).
    - Memperbaiki overflow tombol *Lihat Kalender* di `TugasScreen`, mengaktifkan tombol sortir *Tenggat Waktu* (`TugasScreen`), tombol filter `Icons.tune` + sortir `Terbaru` + kartu *Akses Modul Premium* (`MateriScreen`), serta tombol titik tiga (`Icons.more_horiz`) di `StatsCard` Beranda.
    - Menyelaraskan warna track progress `StatsCard` & `CompetencyCard` menggunakan `AppColors.adaptiveBorder(context)` agar tetap harmonis di Mode Gelap.
    - Menambahkan fitur **Lihat & Hapus Riwayat Presensi QR** (`exam_attendance`) pada `GuruDashboardScreen` dan `GuruPresensiScanScreen`, `deleteExamAttendance()` di `BackendConfig`, `deletePresensiRecord()` di `OfflineSyncService`, serta grant `delete` pada migration `202612080001_week9_presensi_qr.sql`.
    - Menambahkan SQL seed `202612190001_ukk_rpl_tkj_packages_and_materials.sql` berisi 1 paket soal + 2 materi pembelajaran (tautan video YouTube langsung & referensi modul resmi) untuk masing-masing jurusan **RPL** dan **TKJ**.
    - Menambahkan `MateriDetailScreen` dengan **embed media YouTube/PDF/PPT langsung di dalam aplikasi** (iframe di Web via `embedded_media_web.dart` + in-app browser di Android/iOS via `embedded_media_stub.dart`), mengaktifkan tombol **Simpan / Bookmark** & **Tandai Selesai Dipelajari** (`SharedPreferences`), memperbaiki Mode Gelap kartu `MateriScreen`, serta memperbaiki validasi UUID `session_id`, retry otomatis, timestamp `created_at`, dan diagnostik `last_error` pada sinkronisasi antrean `submit_exam_result`.
    - Memperkenalkan maskot resmi **Miko** dengan animasi prosedural hidup (`MikoMascotWidget` berbasis `CustomPainter` — latar transparan tanpa bubble, melambaikan tangan, berkedip, ekor bergoyang, telinga berkedut, dan bernapas lembut) yang tampil bersama **logo resmi UKKMate** di `SplashScreen`, melayang bebas (draggable tanpa bubble) pada `FloatingChatButton`, menyapa pengguna baru di tab **Daftar Akun Baru** (`LoginScreen`), serta hidup di dalam `ChatBotScreen`. Menambahkan chip **Tersimpan (N)** bookmark di `MateriScreen`, migration `202612190002_fix_exam_results_session_id.sql`, dan migration `202612190003_fix_exam_results_legacy_not_null.sql` untuk melepas `NOT NULL` seluruh kolom legacy `exam_results`.
    - Menambahkan fitur **Hapus Riwayat Ujian** (hapus per item & **Hapus Semua**) pada `RiwayatScreen` dengan dialog konfirmasi, `deleteExamResult()` & `clearAllExamResults()` di `BackendConfig`, `removeExamResultById()` di `OfflineSyncService`, serta migration `202612190004_exam_results_delete_policy.sql` agar riwayat yang dihapus siswa langsung hilang di Portal Guru.
    - **Rilis Final `v1.0.0+57`:** Mengunci versi aplikasi di `pubspec.yaml`, `AppVersion`, `AGENTS.md`, dan dokumentasi proyek; merapikan repository GitHub beserta tag rilis `v1.0.0`.

---

## 📂 Struktur Arsitektur Direktori

Proyek ini dibangun menggunakan arsitektur modular berbasis fitur (*feature-first*) yang bersih dan mudah dikembangkan:

```text
lib/
├── core/                                 # Komponen inti & pondasi aplikasi
│   ├── config/
│   │   └── env_config.dart               # Loader konfigurasi .env (flutter_dotenv)
│   ├── services/
│   │   ├── backend_config.dart           # Jembatan integrasi Supabase & Firebase
│   │   └── offline_sync_service.dart     # Cache lokal persisten & antrean sinkronisasi
│   ├── theme/
│   │   ├── app_colors.dart               # Brand identity (Navy, Royal Blue, Green, Orange)
│   │   └── app_text_styles.dart          # Standar tipografi Google Fonts Inter
│   ├── utils/
│   │   └── date_formatter.dart           # Format tanggal dinamis bahasa Indonesia & zona waktu WIB
│   └── widgets/                          # Komponen UI global (CustomCard, StatusBadge, FloatingChatButton)
│
├── features/                             # Modul fitur fungsional
│   ├── auth/                             # Login terpadu, konfirmasi pendaftaran, & Google Auth
│   ├── onboarding/                       # Panduan petunjuk & tutorial interaktif pengguna baru
│   ├── chatbot/                          # Layar percakapan interaktif AI Assistant UKKMate
│   ├── home/                             # Beranda & Dashboard Siswa (dengan penanggalan dinamis)
│   ├── exam/                             # Sesi ujian CBT & hasil ujian (dengan keamanan layar)
│   ├── latihan/                          # Katalog bank soal & latihan mandiri
│   ├── materi/                           # Modul kejuruan & materi video YouTube
│   ├── tugas/                            # Penugasan praktikum laboratorium
│   ├── riwayat/                          # Riwayat ujian & analitik capaian kompetensi
│   ├── sinkronisasi/                     # Mesin Offline-First & antrean sinkronisasi
│   ├── profile/                          # Profil siswa, edit biodata, & tutorial aplikasi
│   ├── navigation/                       # MainNavigation (Bottom Nav Shell siswa)
│   ├── splash/                           # Splash Screen animasi kode murni (Flutter AnimationController)
│   └── guru/                             # Portal Guru: Kelas (DaftarAsesi), BankSoal, Dashboard, Pengaturan
│
└── main.dart                             # Entry point aplikasi & konfigurasi tema
```

---

## 🛠️ Langkah Menjalankan Proyek (Setup & Run)

### Prasyarat:
- Flutter SDK versi `^3.13.0` atau lebih baru (teruji stabil pada Flutter 3.47.1)
- Dart SDK versi `^3.13.0`
- Emulator Android / iOS atau perangkat fisik (Android 5.0 Lollipop / SDK 21+)
- VS Code atau Android Studio dengan ekstensi Flutter & Dart

### Langkah Instalasi:
1. **Clone repositori ini:**
   ```bash
   git clone https://github.com/mykhrll/ukkmate.git
   cd ukkmate
   ```

2. **Siapkan `.env` dan unduh dependencies paket:**
   ```bash
   cp .env.example .env
   flutter pub get
   ```
   *(Isi `.env` dengan URL/Publishable Key Supabase serta API key client Firebase sesuai proyek Anda.)*

### Konfigurasi Firebase Flutter
```bash
dart pub global activate flutterfire_cli
dart pub global run flutterfire_cli:flutterfire configure --project=ukkmate --platforms=android,ios,web
flutter pub get
```
- Perintah tersebut membuat atau memperbarui `lib/firebase_options.dart` dari aplikasi Firebase yang terdaftar.
- Untuk Flutter, gunakan paket Firebase di `pubspec.yaml`; jangan menambahkan Firebase iOS SDK secara manual lewat Swift Package Manager.
- Letakkan `GoogleService-Info.plist` di `ios/Runner/` dan pastikan Bundle ID sama dengan yang didaftarkan di Firebase.
- Letakkan `google-services.json` di `android/app/`; setelah mengaktifkan Google Sign-In, unduh ulang konfigurasi Android dan iOS dari Firebase Console.
- Untuk Android native account picker, aktifkan Google provider di **Firebase Authentication**, daftarkan SHA-1 aplikasi Android, lalu unduh `google-services.json` terbaru. Aplikasi memakai `google_sign_in` dan Firebase Auth credential, bukan Supabase browser OAuth.
- Build dan validasi iOS memerlukan macOS dengan Xcode; konfigurasi Flutter saja belum membuktikan build native berhasil.

### Konfigurasi Supabase Flutter
- Simpan Project URL dan publishable key di `BackendConfig`; publishable key memang ditujukan untuk aplikasi client.
- Jalankan migration `202611120001_profile_signup_metadata.sql`, `202611120002_firebase_auth_bridge.sql`, `202611270001_week8_exam_results_and_tasks_fix.sql`, `202612020001_week9_exam_packages_and_questions.sql`, `202612020002_week9_guru_classes_and_rls.sql`, `202612080001_week9_presensi_qr.sql`, `202612090001_week9_nisn_nip_major_auth.sql`, `202612090002_week10_guru_crud_and_storage.sql`, dan `202612170001_week12_gender_and_nisn_registry.sql` (Minggu 11–12: kolom `jenis_kelamin`, `nisn_registry`, & `lookup_nisn_registry`) dari folder `supabase/migrations/` melalui **Supabase → SQL Editor**.
- **Edge Function AI Chatbot (`gemini-chat` — Minggu 11–12):** Deploy `supabase/functions/gemini-chat/index.ts` ke Supabase Edge Functions (`npx supabase functions deploy gemini-chat --no-verify-jwt`) dan simpan `GEMINI_API_KEY` di **Supabase Dashboard → Edge Functions → Secrets** agar **UKKMate AI Assistant** (`Gemini 3.5 Flash-Lite` / `3 Flash` / `3.1 Pro`) berjalan aman lewat backend.
- **Cara Admin Menambahkan NIP Guru (Firebase + Supabase):**
  1. Buka **Firebase Console → Authentication → Users → Add user**, masukkan email guru (misal `guru.rpl@smkn1.sch.id`) dan kata sandi awal, lalu salin **User UID** (`firebase_uid`).
  2. Buka **Supabase Dashboard → SQL Editor**, jalankan query `insert into public.users (firebase_uid, email, nama, nip, role, major) values ('<FIREBASE_UID>', 'guru.rpl@smkn1.sch.id', 'Nama Guru', '198501012010011001', 'guru', 'RPL') on conflict (firebase_uid) where firebase_uid is not null do update set nip = excluded.nip, role = 'guru', nama = excluded.nama, email = excluded.email, major = excluded.major;`.
  3. Guru selanjutnya bisa masuk di aplikasi menggunakan **18 digit NIP + kata sandi** (atau email) dan otomatis diarahkan ke Portal Guru.
- Untuk mencegah Supabase Free Tier auto-pause saat idle 7 hari, tambahkan GitHub Repository Secrets `SUPABASE_URL` dan `SUPABASE_PUBLISHABLE_KEY` agar workflow `.github/workflows/supabase_keepalive.yml` aktif menjaga database tetap online.
- Di **Supabase → Authentication → Third-Party Auth**, tambahkan Firebase dengan Project ID `ukkmate`; Supabase memakai Firebase ID token untuk memeriksa RLS. Jangan gunakan **Authentication → Providers → Google** Supabase untuk tombol Google native aplikasi.
- Buat bucket private `avatars`, `materials`, dan `assignments`, lalu jalankan policies Storage yang sesuai dengan pola path `<firebase-uid>/...`.
- Pastikan schema `public` tersedia di Data API dan policy RLS tabel `users`, `materials`, serta `tasks` sudah aktif.
- Di Firebase Console, aktifkan provider Google dan pastikan SHA-1 dari signing certificate APK sudah terdaftar. Jika Firebase OAuth client dihapus, perbarui konfigurasi Google/Firebase lalu unduh `google-services.json` terbaru sebelum build dan instal ulang APK.
- Error `deleted_client` dari Supabase Google Provider tidak berlaku untuk flow native Firebase; flow aplikasi tidak memakai redirect OAuth Supabase.
- Login email/password dan Google dikelola Firebase; NISN/NIP hanya data profil. Role guru harus ditetapkan oleh admin, bukan pengguna client.
- Tabel `exam_results`, `exam_packages`, `questions`, `classes`, dan `class_members` serta policy RLS lintas kelas bagi guru telah tersedia di `supabase/migrations/`; pastikan seluruh file migration tersebut sudah dijalankan di proyek Supabase aktif dan akun guru/admin diberi role `guru`/`admin` langsung di database (bukan oleh pengguna client).
- Integrasi sekarang dikumpulkan di `BackendConfig`; pemisahan ke `auth_service.dart`, `supabase_service.dart`, dan `firebase_service.dart` masih menjadi perapian arsitektur berikutnya.
- Aktifkan Row Level Security (RLS) dan buat policy sebelum tabel diakses dari aplikasi.
- Jangan pernah menaruh service-role atau secret API key di aplikasi Flutter atau repositori.

### Keamanan kredensial
- Firebase API key dan Supabase publishable key adalah konfigurasi client yang memang terlihat di aplikasi; batasi penggunaannya pada layanan yang diperlukan dan lindungi data memakai RLS, Storage policies, serta aturan Firebase.
- OAuth client secret, Supabase secret/service-role, signing key, dan password hanya untuk lingkungan backend tepercaya; jangan simpan di Flutter, Git, atau chat.
- File `.env`, folder `secrets/`, dan keystore lokal diabaikan oleh Git.

3. **Verifikasi kesehatan kode & pengujian:**
   ```bash
   flutter analyze
   flutter test
   ```
   *(Pastikan status `No issues found!` dan seluruh test lulus)*

4. **Jalankan aplikasi:**
   ```bash
   flutter run
   ```

---

## 📄 Berkas Deklarasi AI
Dokumentasi transparansi penggunaan kecerdasan buatan, pembagian peran, linimasa mingguan, studi kasus perbaikan, dan kepatuhan integritas akademik dicatat secara lengkap pada berkas:
👉 **[AI_DECLARATION.md](AI_DECLARATION.md)**
