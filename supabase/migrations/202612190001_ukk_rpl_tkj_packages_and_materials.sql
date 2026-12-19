-- Seed 1 Paket Soal + Materi (Video YouTube & PDF/Dokumentasi) untuk RPL dan TKJ
-- Jalankan langsung di Supabase Dashboard -> SQL Editor

-- ============================================================================
-- 1. PAKET SOAL UKK RPL & TKJ (1 Paket RPL + 1 Paket TKJ)
-- ============================================================================
insert into public.exam_packages (
  id,
  title,
  description,
  category,
  difficulty,
  question_count,
  duration_minutes,
  is_featured,
  is_offline_default
)
values
  (
    '22222222-2222-4222-8222-222222222101',
    'Paket Utama UKK RPL 2026: Web MVC, REST API & SQL',
    'Simulasi resmi persiapan UKK Rekayasa Perangkat Lunak mencakup arsitektur MVC, RESTful API, normalisasi basis data, query JOIN, dan keamanan aplikasi web.',
    'Pemrograman Web',
    'Simulasi UKK (Mahir)',
    5,
    45,
    true,
    true
  ),
  (
    '22222222-2222-4222-8222-222222222102',
    'Paket Utama UKK TKJ 2026: MikroTik VLAN, Routing & Server',
    'Simulasi resmi persiapan UKK Teknik Komputer dan Jaringan mencakup subnetting VLSM, konfigurasi VLAN 802.1Q, routing dinamis OSPF, firewall MikroTik, dan server Linux.',
    'Jaringan Komputer',
    'Simulasi UKK (Mahir)',
    5,
    45,
    true,
    true
  )
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  category = excluded.category,
  difficulty = excluded.difficulty,
  question_count = excluded.question_count,
  duration_minutes = excluded.duration_minutes,
  is_featured = excluded.is_featured,
  is_offline_default = excluded.is_offline_default;

-- ============================================================================
-- 2. BUTIR SOAL PAKET RPL (5 Soal) & PAKET TKJ (5 Soal)
-- ============================================================================
insert into public.questions (
  id,
  package_id,
  question_text,
  options,
  correct_index,
  explanation,
  order_index
)
values
  -- Soal RPL
  (
    '33333333-3333-4333-8333-333333330101',
    '22222222-2222-4222-8222-222222222101',
    'Pada arsitektur MVC (Model-View-Controller), komponen manakah yang bertugas menangani logika bisnis dan interaksi langsung dengan tabel basis data?',
    '["View", "Controller", "Model", "Router"]'::jsonb,
    2,
    'Model merepresentasikan struktur data, validasi aturan bisnis, serta query ke basis data; View menangani tampilan UI; Controller mengatur alur request dan response.',
    1
  ),
  (
    '33333333-3333-4333-8333-333333330102',
    '22222222-2222-4222-8222-222222222101',
    'Saat membuat endpoint REST API untuk menambahkan data siswa baru melalui metode POST dan berhasil disimpan, kode status HTTP paling tepat yang dikembalikan server adalah...',
    '["200 OK", "201 Created", "204 No Content", "400 Bad Request"]'::jsonb,
    1,
    'Status 201 Created menandakan permintaan POST berhasil memproses dan menciptakan resource baru di server.',
    2
  ),
  (
    '33333333-3333-4333-8333-333333330103',
    '22222222-2222-4222-8222-222222222101',
    'Dalam perancangan database relasional, syarat utama agar suatu tabel memenuhi Bentuk Normal Ketiga (3NF) adalah...',
    '["Memiliki minimal dua primary key", "Sudah dalam 2NF dan tidak ada dependensi transitif antar kolom non-key", "Seluruh kolom digabung menjadi satu tabel besar", "Menghapus seluruh foreign key pada tabel transaksi"]'::jsonb,
    1,
    '3NF mensyaratkan tabel sudah memenuhi 2NF dan setiap atribut bukan kunci tidak bergantung secara transitif pada atribut bukan kunci lainnya.',
    3
  ),
  (
    '33333333-3333-4333-8333-333333330104',
    '22222222-2222-4222-8222-222222222101',
    'Teknik paling efektif untuk mencegah serangan SQL Injection pada aplikasi web berbasis PHP/Laravel atau Node.js adalah...',
    '["Menyembunyikan pesan error di browser saja", "Menggunakan Prepared Statements / Parameterized Queries", "Mengubah method form menjadi GET", "Menambahkan komentar HTML pada form login"]'::jsonb,
    1,
    'Prepared Statements memisahkan struktur perintah SQL dari data input pengguna sehingga karakter berbahaya tidak dieksekusi sebagai sintaks query.',
    4
  ),
  (
    '33333333-3333-4333-8333-333333330105',
    '22222222-2222-4222-8222-222222222101',
    'Query SQL yang digunakan untuk menampilkan seluruh data siswa meskipun siswa tersebut belum memiliki catatan nilai ujian pada tabel exam_results adalah...',
    '["INNER JOIN", "CROSS JOIN", "LEFT JOIN", "SELF JOIN"]'::jsonb,
    2,
    'LEFT JOIN mempertahankan seluruh baris dari tabel kiri (users/siswa) meskipun belum ada pasangan baris yang cocok pada tabel kanan (exam_results).',
    5
  ),

  -- Soal TKJ
  (
    '33333333-3333-4333-8333-333333330201',
    '22222222-2222-4222-8222-222222222102',
    'Sebuah lab komputer SMK membutuhkan jaringan untuk 28 host aktif. Prefix subnet mask IPv4 paling efisien menggunakan metode VLSM adalah...',
    '["/26 (255.255.255.192)", "/27 (255.255.255.224)", "/28 (255.255.255.240)", "/25 (255.255.255.128)"]'::jsonb,
    1,
    'Prefix /27 memiliki 5 bit host (2^5 - 2 = 30 host usable), cukup dan paling hemat untuk kebutuhan 28 host aktif.',
    1
  ),
  (
    '33333333-3333-4333-8333-333333330202',
    '22222222-2222-4222-8222-222222222102',
    'Standar IEEE yang digunakan untuk melakukan VLAN tagging pada port trunk antar switch manageable dan router MikroTik adalah...',
    '["IEEE 802.11ac", "IEEE 802.1Q", "IEEE 802.3af", "IEEE 802.1X"]'::jsonb,
    1,
    'IEEE 802.1Q menyisipkan tag VLAN ID sebesar 4 byte pada frame Ethernet agar banyak VLAN dapat melewati satu jalur trunk.',
    2
  ),
  (
    '33333333-3333-4333-8333-333333330203',
    '22222222-2222-4222-8222-222222222102',
    'Pada MikroTik RouterOS, action firewall NAT yang tepat agar seluruh client jaringan lokal (LAN) dapat mengakses internet melalui satu IP publik dinamis dari ISP adalah...',
    '["dst-nat", "masquerade", "passthrough", "tarpit"]'::jsonb,
    1,
    'Action masquerade pada chain srcnat otomatis menerjemahkan IP privat LAN menjadi IP publik pada interface WAN keluar.',
    3
  ),
  (
    '33333333-3333-4333-8333-333333330204',
    '22222222-2222-4222-8222-222222222102',
    'Protokol routing dinamis bertipe Link-State yang menghitung jalur terpendek menggunakan algoritma Dijkstra (SPF) dan umum dipakai pada jaringan kampus/enterprise adalah...',
    '["RIPv2", "OSPF", "Static Default Route", "ARP"]'::jsonb,
    1,
    'OSPF (Open Shortest Path First) adalah protokol routing Link-State yang menggunakan algoritma Shortest Path First (Dijkstra).',
    4
  ),
  (
    '33333333-3333-4333-8333-333333330205',
    '22222222-2222-4222-8222-222222222102',
    'Perintah pada Linux Debian/Ubuntu untuk menguji sintaks konfigurasi Nginx sebelum melakukan reload layanan web server adalah...',
    '["nginx -s stop", "nginx -t", "systemctl status apache2", "ufw reload"]'::jsonb,
    1,
    'Perintah nginx -t (test configuration) memvalidasi file konfigurasi Nginx tanpa mengganggu layanan yang sedang berjalan.',
    5
  )
on conflict (id) do update set
  package_id = excluded.package_id,
  question_text = excluded.question_text,
  options = excluded.options,
  correct_index = excluded.correct_index,
  explanation = excluded.explanation,
  order_index = excluded.order_index;

-- ============================================================================
-- 3. MATERI PEMBELAJARAN RPL & TKJ (Video YouTube & PDF / Modul Resmi)
-- ============================================================================
insert into public.materials (id, title, category, content, link)
values
  -- Materi RPL (Video YouTube & PDF/Dokumentasi)
  (
    '44444444-4444-4444-8444-444444440101',
    'Video Tutorial UKK RPL: Laravel MVC & RESTful API',
    'RPL - Pemrograman Web',
    'Video pembelajaran terstruktur membahas arsitektur MVC, routing, controller, migrasi database, serta pembuatan endpoint RESTful API untuk persiapan Uji Kompetensi Keahlian (UKK) RPL.',
    'https://www.youtube.com/results?search_query=tutorial+laravel+rest+api+bahasa+indonesia'
  ),
  (
    '44444444-4444-4444-8444-444444440102',
    'Modul & Buku PDF: Pemrograman Web & Basis Data SQL (RPL)',
    'RPL - Basis Data & SQL',
    'Referensi dokumentasi resmi & modul PDF pembelajaran Pemrograman Web, HTTP/REST, normalisasi basis data relasional (1NF-3NF), serta keamanan SQL Injection untuk siswa SMK RPL.',
    'https://developer.mozilla.org/id/docs/Learn'
  ),

  -- Materi TKJ (Video YouTube & PDF/Dokumentasi)
  (
    '44444444-4444-4444-8444-444444440201',
    'Video Praktikum UKK TKJ: VLAN & Inter-VLAN Routing MikroTik',
    'TKJ - Jaringan Komputer',
    'Video panduan praktikum konfigurasi VLAN ID 802.1Q, trunk port, IP gateway, DHCP Server, serta pengujian koneksi antar VLAN pada Winbox MikroTik sesuai kisi-kisi UKK TKJ.',
    'https://www.youtube.com/results?search_query=tutorial+inter+vlan+routing+mikrotik+smk+tkj'
  ),
  (
    '44444444-4444-4444-8444-444444440202',
    'Modul & Dokumentasi Resmi: MikroTik RouterOS & Firewall',
    'TKJ - Administrasi Server',
    'Dokumentasi resmi MikroTik RouterOS mencakup konfigurasi Bridge VLAN Filtering, NAT Masquerade, Routing OSPF, dan Firewall Filter untuk persiapan asesmen laboratorium TKJ.',
    'https://help.mikrotik.com/docs/spaces/ROS/pages/328068/RouterOS'
  )
on conflict (id) do update set
  title = excluded.title,
  category = excluded.category,
  content = excluded.content,
  link = excluded.link;
