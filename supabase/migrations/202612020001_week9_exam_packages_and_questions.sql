-- Week 9 Migration: Exam packages & questions bank with RLS + starter UKK seed data

-- 1. Create exam_packages table
create table if not exists public.exam_packages (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null default '',
  category text not null default 'RPL',
  difficulty text not null default 'Menengah',
  question_count integer not null default 10,
  duration_minutes integer not null default 45,
  is_featured boolean not null default false,
  is_offline_default boolean not null default true,
  created_at timestamptz not null default now()
);

-- 2. Create questions table
create table if not exists public.questions (
  id uuid primary key default gen_random_uuid(),
  package_id uuid not null references public.exam_packages(id) on delete cascade,
  question_text text not null,
  options jsonb not null default '[]'::jsonb,
  correct_index integer not null default 0,
  explanation text not null default '',
  order_index integer not null default 1,
  created_at timestamptz not null default now()
);

create index if not exists questions_package_order_idx
  on public.questions (package_id, order_index);

-- 3. Enable RLS & read grants for authenticated Firebase users
alter table public.exam_packages enable row level security;
alter table public.questions enable row level security;

grant select on table public.exam_packages to anon, authenticated;
grant select on table public.questions to anon, authenticated;

drop policy if exists firebase_exam_packages_read on public.exam_packages;
create policy firebase_exam_packages_read
on public.exam_packages for select to anon, authenticated
using ((select public.is_ukkmate_firebase_user()));

drop policy if exists firebase_questions_read on public.questions;
create policy firebase_questions_read
on public.questions for select to anon, authenticated
using ((select public.is_ukkmate_firebase_user()));

-- 4. Seed starter UKK packages & questions idempotently
insert into public.exam_packages (
  id, title, description, category, difficulty, question_count, duration_minutes, is_featured, is_offline_default
)
values
  (
    '11111111-1111-4111-8111-111111111101',
    'Paket A: Pemrograman Web & REST API',
    'Studi kasus arsitektur MVC, endpoint RESTful API, autentikasi JWT, status HTTP, dan keamanan client-server.',
    'Pemrograman Web',
    'Kasus UKK (Mahir)',
    5,
    45,
    true,
    true
  ),
  (
    '11111111-1111-4111-8111-111111111102',
    'Paket B: Basis Data Relasional & Normalisasi SQL',
    'Penerapan 1NF-3NF, primary & foreign key, INNER/LEFT JOIN, serta pengamanan akses baris RLS PostgreSQL.',
    'Basis Data & SQL',
    'Level 2 (Menengah)',
    5,
    40,
    false,
    true
  ),
  (
    '11111111-1111-4111-8111-111111111103',
    'Paket C: Administrasi Server & Jaringan TKJ',
    'Subnetting IPv4/VLSM, VLAN trunking 802.1Q, routing OSPF, serta aturan firewall MikroTik dan reverse proxy Nginx.',
    'Jaringan Komputer',
    'Kasus UKK (Mahir)',
    5,
    45,
    false,
    false
  ),
  (
    '11111111-1111-4111-8111-111111111104',
    'Paket D: Pemrograman Berorientasi Objek & Pengujian',
    'Konsep Encapsulation, Inheritance, Polymorphism, Abstraction, serta pengujian Black-box dan arsitektur Offline-First.',
    'Pemrograman Objek',
    'Level 1 (Dasar)',
    5,
    35,
    false,
    true
  )
on conflict (id) do nothing;

insert into public.questions (
  id, package_id, question_text, options, correct_index, explanation, order_index
)
values
  (
    '22222222-2222-4222-8222-222222222101',
    '11111111-1111-4111-8111-111111111101',
    'Dalam rekayasa perangkat lunak, apa kepanjangan dan fungsi utama pola arsitektur MVC?',
    '["Model, View, Controller — memisahkan data, tampilan, dan alur logika","Module, View, Component — menggabungkan database langsung ke UI","Model, Variable, Component — mengelola memori aplikasi mobile","Module, Variable, Controller — mengatur routing jaringan lokal"]'::jsonb,
    0,
    'MVC memisahkan Model (data dan aturan bisnis), View (antarmuka), serta Controller (pengolah input pengguna).',
    1
  ),
  (
    '22222222-2222-4222-8222-222222222102',
    '11111111-1111-4111-8111-111111111101',
    'Method HTTP manakah yang paling tepat untuk memperbarui sebagian kolom pada resource REST API?',
    '["GET","DELETE","PATCH","HEAD"]'::jsonb,
    2,
    'PATCH melakukan pembaruan parsial pada resource tertentu, sedangkan PUT mengganti keseluruhan payload resource.',
    2
  ),
  (
    '22222222-2222-4222-8222-222222222103',
    '11111111-1111-4111-8111-111111111101',
    'Kode status HTTP 401 (Unauthorized) menandakan bahwa request gagal karena?',
    '["Server mengalami crash internal","Token atau kredensial autentikasi tidak valid atau belum dikirim","Endpoint URL tidak ditemukan","Ukuran berkas melebihi batas"]'::jsonb,
    1,
    'Status 401 menandakan klien belum terautentikasi atau JWT/token akses tidak sah.',
    3
  ),
  (
    '22222222-2222-4222-8222-222222222104',
    '11111111-1111-4111-8111-111111111101',
    'Mengapa secret key seperti Supabase service_role tidak boleh disimpan di kode aplikasi Flutter?',
    '["Flutter tidak mendukung string panjang","Aplikasi client dapat didekompilasi sehingga secret dapat membypass seluruh RLS","Service_role hanya berjalan di Linux","Memperbesar ukuran APK melebihi 100 MB"]'::jsonb,
    1,
    'Kode APK bisa dibongkar ulang; kunci service_role melewati RLS sehingga hanya boleh ada di backend tepercaya.',
    4
  ),
  (
    '22222222-2222-4222-8222-222222222105',
    '11111111-1111-4111-8111-111111111101',
    'Bagian manakah pada JSON Web Token (JWT) yang memverifikasi keaslian token terhadap manipulasi?',
    '["Header","Payload","Signature","Query String"]'::jsonb,
    2,
    'Signature dibuat dari hash Header + Payload dengan secret/private key sehingga perubahan isi token dapat terdeteksi.',
    5
  ),
  (
    '22222222-2222-4222-8222-222222222201',
    '11111111-1111-4111-8111-111111111102',
    'Normalisasi basis data ke bentuk 3NF (Third Normal Form) bertujuan utama untuk?',
    '["Memperbanyak duplikasi kolom","Menghilangkan dependensi transitif antar kolom non-key","Menghapus seluruh primary key","Mengubah tabel menjadi file JSON statis"]'::jsonb,
    1,
    'Pada 3NF, setiap atribut bukan kunci bergantung langsung pada primary key tanpa ketergantungan transitif.',
    1
  ),
  (
    '22222222-2222-4222-8222-222222222202',
    '11111111-1111-4111-8111-111111111102',
    'Perintah SQL manakah yang mengembalikan hanya baris yang memiliki pasangan cocok di kedua tabel?',
    '["LEFT JOIN","CROSS JOIN","INNER JOIN","FULL OUTER JOIN"]'::jsonb,
    2,
    'INNER JOIN menyaring hasil agar hanya baris dengan kecocokan kunci di kedua tabel yang tampil.',
    2
  ),
  (
    '22222222-2222-4222-8222-222222222203',
    '11111111-1111-4111-8111-111111111102',
    'Fungsi Row Level Security (RLS) pada PostgreSQL/Supabase adalah?',
    '["Mempercepat animasi antarmuka","Membatasi baris yang boleh diakses/diubah berdasarkan identitas/JWT pengguna","Mengompresi gambar di Storage","Menjalankan build APK paralel"]'::jsonb,
    1,
    'RLS menerapkan kebijakan keamanan di tingkat baris database berdasarkan klaim auth.jwt().',
    3
  ),
  (
    '22222222-2222-4222-8222-222222222204',
    '11111111-1111-4111-8111-111111111102',
    'Constraint apa yang menjaga agar nilai kolom relasi selalu merujuk ke baris valid pada tabel induk?',
    '["CHECK","DEFAULT","FOREIGN KEY","INDEX"]'::jsonb,
    2,
    'FOREIGN KEY menegakkan integritas referensial antar tabel anak dan induk.',
    4
  ),
  (
    '22222222-2222-4222-8222-222222222205',
    '11111111-1111-4111-8111-111111111102',
    'Klausa SQL yang digunakan untuk menyaring hasil agregasi GROUP BY (misalnya COUNT(*) > 5) adalah?',
    '["WHERE","HAVING","ORDER BY","DISTINCT"]'::jsonb,
    1,
    'WHERE menyaring baris sebelum pengelompokan, sedangkan HAVING menyaring hasil setelah GROUP BY.',
    5
  ),
  (
    '22222222-2222-4222-8222-222222222301',
    '11111111-1111-4111-8111-111111111103',
    'Pada desain jaringan TKJ, subnet mask /26 dalam notasi desimal bertitik (IPv4) adalah?',
    '["255.255.255.128","255.255.255.192","255.255.255.224","255.255.255.240"]'::jsonb,
    1,
    'Prefix /26 menyalakan 2 bit di oktet ke-4 (128 + 64 = 192), sehingga mask menjadi 255.255.255.192.',
    1
  ),
  (
    '22222222-2222-4222-8222-222222222302',
    '11111111-1111-4111-8111-111111111103',
    'Standar IEEE yang digunakan untuk penandaan frame VLAN (VLAN Tagging/Trunking) adalah?',
    '["IEEE 802.11ac","IEEE 802.1Q","IEEE 802.3af","IEEE 802.15"]'::jsonb,
    1,
    'IEEE 802.1Q menyisipkan 4-byte VLAN tag ke header frame Ethernet untuk jalur trunk antar switch.',
    2
  ),
  (
    '22222222-2222-4222-8222-222222222303',
    '11111111-1111-4111-8111-111111111103',
    'Pada firewall MikroTik, aksi NAT agar jaringan LAN lokal bisa mengakses internet melalui IP publik WAN adalah?',
    '["dst-nat + redirect","src-nat + masquerade","drop + forward","accept + input"]'::jsonb,
    1,
    'Chain srcnat dengan action masquerade menerjemahkan IP privat LAN menjadi IP publik antarmuka keluar.',
    3
  ),
  (
    '22222222-2222-4222-8222-222222222304',
    '11111111-1111-4111-8111-111111111103',
    'Perintah Linux untuk memeriksa status layanan web server Nginx pada sistem berbasis systemd adalah?',
    '["systemctl status nginx","chmod 755 nginx","ifconfig nginx up","apt remove nginx"]'::jsonb,
    0,
    'systemctl status <service> menampilkan status aktif, PID, dan log singkat layanan systemd.',
    4
  ),
  (
    '22222222-2222-4222-8222-222222222305',
    '11111111-1111-4111-8111-111111111103',
    'Protokol routing dinamis interior bertipe Link-State yang umum diujikan pada topologi multi-router SMK adalah?',
    '["RIPv1","OSPF","SMTP","ARP"]'::jsonb,
    1,
    'OSPF (Open Shortest Path First) menggunakan algoritma Dijkstra (SPF) untuk menentukan rute terpendek.',
    5
  ),
  (
    '22222222-2222-4222-8222-222222222401',
    '11111111-1111-4111-8111-111111111104',
    'Jenis pengujian perangkat lunak yang fokus menguji input dan output tanpa melihat kode sumber disebut?',
    '["White-box Testing","Unit Profiling","Black-box Testing","Static Linting"]'::jsonb,
    2,
    'Black-box Testing menguji kesesuaian fungsional aplikasi terhadap spesifikasi pengguna dari sisi luar.',
    1
  ),
  (
    '22222222-2222-4222-8222-222222222402',
    '11111111-1111-4111-8111-111111111104',
    'Prinsip OOP yang menyembunyikan detail atribut internal class dan membatasi akses melalui getter/setter adalah?',
    '["Polymorphism","Encapsulation","Recursion","Overloading"]'::jsonb,
    1,
    'Encapsulation membungkus data dan method dalam satu unit serta melindungi integritas state objek.',
    2
  ),
  (
    '22222222-2222-4222-8222-222222222403',
    '11111111-1111-4111-8111-111111111104',
    'Dalam arsitektur Offline-First, fungsi utama antrean sinkronisasi lokal (sync queue) adalah?',
    '["Menghapus data siswa saat offline","Menyimpan perubahan lokal sementara lalu mengirimkannya saat perangkat kembali online","Menonaktifkan layar login","Menggantikan validasi RLS server"]'::jsonb,
    1,
    'Sync queue menjaga transaksi yang terjadi saat terputus internet tetap aman hingga tersinkron ke server.',
    3
  ),
  (
    '22222222-2222-4222-8222-222222222404',
    '11111111-1111-4111-8111-111111111104',
    'Kemampuan subclass untuk menyediakan implementasi berbeda dari method yang didefinisikan di superclass disebut?',
    '["Method Overriding (Polymorphism)","Aggregation","Serialization","Singleton"]'::jsonb,
    0,
    'Method overriding merupakan wujud polymorphism runtime agar subclass menyesuaikan perilaku warisan superclass.',
    4
  ),
  (
    '22222222-2222-4222-8222-222222222405',
    '11111111-1111-4111-8111-111111111104',
    'Perintah Flutter untuk memeriksa peringatan analisis statis dan potensi bug kode sebelum build adalah?',
    '["flutter analyze","flutter clean","flutter pub cache","flutter doctor --android-licenses"]'::jsonb,
    0,
    'flutter analyze menjalankan Dart analyzer guna mendeteksi error tipe, unused import, dan pelanggaran lint.',
    5
  )
on conflict (id) do nothing;
