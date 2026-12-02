/// Shared question & starter exam package definitions used across CBT sessions,
/// practice drills, and offline fallback storage.
class UkkQuestion {
  final String id;
  final String questionText;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  const UkkQuestion({
    required this.id,
    required this.questionText,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  factory UkkQuestion.fromMap(Map<String, dynamic> map) {
    final rawOptions = map['options'];
    final parsedOptions = rawOptions is List
        ? rawOptions.map((item) => item.toString()).toList()
        : const <String>[];
    return UkkQuestion(
      id: map['id']?.toString() ?? '',
      questionText: map['question_text']?.toString() ?? '',
      options: parsedOptions,
      correctIndex: (map['correct_index'] as num?)?.toInt() ?? 0,
      explanation: map['explanation']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'question_text': questionText,
        'options': options,
        'correct_index': correctIndex,
        'explanation': explanation,
      };
}

class UkkQuestionBank {
  UkkQuestionBank._();

  static const String webPackageId = '11111111-1111-4111-8111-111111111101';
  static const String dbPackageId = '11111111-1111-4111-8111-111111111102';
  static const String tkjPackageId = '11111111-1111-4111-8111-111111111103';
  static const String oopPackageId = '11111111-1111-4111-8111-111111111104';

  static final List<Map<String, dynamic>> defaultPackages = [
    {
      'id': webPackageId,
      'title': 'Paket A: Pemrograman Web & REST API',
      'description':
          'Studi kasus arsitektur MVC, endpoint RESTful API, autentikasi JWT, status HTTP, dan keamanan client-server.',
      'category': 'Pemrograman Web',
      'difficulty': 'Kasus UKK (Mahir)',
      'question_count': 5,
      'duration_minutes': 45,
      'is_featured': true,
      'is_offline_default': true,
    },
    {
      'id': dbPackageId,
      'title': 'Paket B: Basis Data Relasional & Normalisasi SQL',
      'description':
          'Penerapan 1NF-3NF, primary & foreign key, INNER/LEFT JOIN, serta pengamanan akses baris RLS PostgreSQL.',
      'category': 'Basis Data & SQL',
      'difficulty': 'Level 2 (Menengah)',
      'question_count': 5,
      'duration_minutes': 40,
      'is_featured': false,
      'is_offline_default': true,
    },
    {
      'id': tkjPackageId,
      'title': 'Paket C: Administrasi Server & Jaringan TKJ',
      'description':
          'Subnetting IPv4/VLSM, VLAN trunking 802.1Q, routing OSPF, serta aturan firewall MikroTik dan reverse proxy Nginx.',
      'category': 'Jaringan Komputer',
      'difficulty': 'Kasus UKK (Mahir)',
      'question_count': 5,
      'duration_minutes': 45,
      'is_featured': false,
      'is_offline_default': false,
    },
    {
      'id': oopPackageId,
      'title': 'Paket D: Pemrograman Berorientasi Objek & Pengujian',
      'description':
          'Konsep Encapsulation, Inheritance, Polymorphism, Abstraction, serta pengujian Black-box dan arsitektur Offline-First.',
      'category': 'Pemrograman Objek',
      'difficulty': 'Level 1 (Dasar)',
      'question_count': 5,
      'duration_minutes': 35,
      'is_featured': false,
      'is_offline_default': true,
    },
  ];

  static final Map<String, List<UkkQuestion>> _questionsByPackage = {
    webPackageId: const [
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222101',
        questionText:
            'Dalam rekayasa perangkat lunak, apa kepanjangan dan fungsi utama pola arsitektur MVC?',
        options: [
          'Model, View, Controller — memisahkan data, tampilan, dan alur logika',
          'Module, View, Component — menggabungkan database langsung ke UI',
          'Model, Variable, Component — mengelola memori aplikasi mobile',
          'Module, Variable, Controller — mengatur routing jaringan lokal',
        ],
        correctIndex: 0,
        explanation:
            'MVC memisahkan Model (data dan aturan bisnis), View (antarmuka), serta Controller (pengolah input pengguna).',
      ),
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222102',
        questionText:
            'Method HTTP manakah yang paling tepat untuk memperbarui sebagian kolom pada resource REST API?',
        options: ['GET', 'DELETE', 'PATCH', 'HEAD'],
        correctIndex: 2,
        explanation:
            'PATCH melakukan pembaruan parsial pada resource tertentu, sedangkan PUT mengganti keseluruhan payload resource.',
      ),
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222103',
        questionText:
            'Kode status HTTP 401 (Unauthorized) menandakan bahwa request gagal karena?',
        options: [
          'Server mengalami crash internal',
          'Token atau kredensial autentikasi tidak valid atau belum dikirim',
          'Endpoint URL tidak ditemukan',
          'Ukuran berkas melebihi batas',
        ],
        correctIndex: 1,
        explanation:
            'Status 401 menandakan klien belum terautentikasi atau JWT/token akses tidak sah.',
      ),
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222104',
        questionText:
            'Mengapa secret key seperti Supabase service_role tidak boleh disimpan di kode aplikasi Flutter?',
        options: [
          'Flutter tidak mendukung string panjang',
          'Aplikasi client dapat didekompilasi sehingga secret dapat membypass seluruh RLS',
          'Service_role hanya berjalan di Linux',
          'Memperbesar ukuran APK melebihi 100 MB',
        ],
        correctIndex: 1,
        explanation:
            'Kode APK bisa dibongkar ulang; kunci service_role melewati RLS sehingga hanya boleh ada di backend tepercaya.',
      ),
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222105',
        questionText:
            'Bagian manakah pada JSON Web Token (JWT) yang memverifikasi keaslian token terhadap manipulasi?',
        options: ['Header', 'Payload', 'Signature', 'Query String'],
        correctIndex: 2,
        explanation:
            'Signature dibuat dari hash Header + Payload dengan secret/private key sehingga perubahan isi token dapat terdeteksi.',
      ),
    ],
    dbPackageId: const [
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222201',
        questionText:
            'Normalisasi basis data ke bentuk 3NF (Third Normal Form) bertujuan utama untuk?',
        options: [
          'Memperbanyak duplikasi kolom',
          'Menghilangkan dependensi transitif antar kolom non-key',
          'Menghapus seluruh primary key',
          'Mengubah tabel menjadi file JSON statis',
        ],
        correctIndex: 1,
        explanation:
            'Pada 3NF, setiap atribut bukan kunci bergantung langsung pada primary key tanpa ketergantungan transitif.',
      ),
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222202',
        questionText:
            'Perintah SQL manakah yang mengembalikan hanya baris yang memiliki pasangan cocok di kedua tabel?',
        options: ['LEFT JOIN', 'CROSS JOIN', 'INNER JOIN', 'FULL OUTER JOIN'],
        correctIndex: 2,
        explanation:
            'INNER JOIN menyaring hasil agar hanya baris dengan kecocokan kunci di kedua tabel yang tampil.',
      ),
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222203',
        questionText:
            'Fungsi Row Level Security (RLS) pada PostgreSQL/Supabase adalah?',
        options: [
          'Mempercepat animasi antarmuka',
          'Membatasi baris yang boleh diakses/diubah berdasarkan identitas/JWT pengguna',
          'Mengompresi gambar di Storage',
          'Menjalankan build APK paralel',
        ],
        correctIndex: 1,
        explanation:
            'RLS menerapkan kebijakan keamanan di tingkat baris database berdasarkan klaim auth.jwt().',
      ),
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222204',
        questionText:
            'Constraint apa yang menjaga agar nilai kolom relasi selalu merujuk ke baris valid pada tabel induk?',
        options: ['CHECK', 'DEFAULT', 'FOREIGN KEY', 'INDEX'],
        correctIndex: 2,
        explanation:
            'FOREIGN KEY menegakkan integritas referensial antar tabel anak dan induk.',
      ),
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222205',
        questionText:
            'Klausa SQL yang digunakan untuk menyaring hasil agregasi GROUP BY (misalnya COUNT(*) > 5) adalah?',
        options: ['WHERE', 'HAVING', 'ORDER BY', 'DISTINCT'],
        correctIndex: 1,
        explanation:
            'WHERE menyaring baris sebelum pengelompokan, sedangkan HAVING menyaring hasil setelah GROUP BY.',
      ),
    ],
    tkjPackageId: const [
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222301',
        questionText:
            'Pada desain jaringan TKJ, subnet mask /26 dalam notasi desimal bertitik (IPv4) adalah?',
        options: [
          '255.255.255.128',
          '255.255.255.192',
          '255.255.255.224',
          '255.255.255.240',
        ],
        correctIndex: 1,
        explanation:
            'Prefix /26 menyalakan 2 bit di oktet ke-4 (128 + 64 = 192), sehingga mask menjadi 255.255.255.192.',
      ),
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222302',
        questionText:
            'Standar IEEE yang digunakan untuk penandaan frame VLAN (VLAN Tagging/Trunking) adalah?',
        options: ['IEEE 802.11ac', 'IEEE 802.1Q', 'IEEE 802.3af', 'IEEE 802.15'],
        correctIndex: 1,
        explanation:
            'IEEE 802.1Q menyisipkan 4-byte VLAN tag ke header frame Ethernet untuk jalur trunk antar switch.',
      ),
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222303',
        questionText:
            'Pada firewall MikroTik, aksi NAT agar jaringan LAN lokal bisa mengakses internet melalui IP publik WAN adalah?',
        options: [
          'dst-nat + redirect',
          'src-nat + masquerade',
          'drop + forward',
          'accept + input',
        ],
        correctIndex: 1,
        explanation:
            'Chain srcnat dengan action masquerade menerjemahkan IP privat LAN menjadi IP publik antarmuka keluar.',
      ),
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222304',
        questionText:
            'Perintah Linux untuk memeriksa status layanan web server Nginx pada sistem berbasis systemd adalah?',
        options: [
          'systemctl status nginx',
          'chmod 755 nginx',
          'ifconfig nginx up',
          'apt remove nginx',
        ],
        correctIndex: 0,
        explanation:
            'systemctl status <service> menampilkan status aktif, PID, dan log singkat layanan systemd.',
      ),
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222305',
        questionText:
            'Protokol routing dinamis interior bertipe Link-State yang umum diujikan pada topologi multi-router SMK adalah?',
        options: ['RIPv1', 'OSPF', 'SMTP', 'ARP'],
        correctIndex: 1,
        explanation:
            'OSPF (Open Shortest Path First) menggunakan algoritma Dijkstra (SPF) untuk menentukan rute terpendek.',
      ),
    ],
    oopPackageId: const [
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222401',
        questionText:
            'Jenis pengujian perangkat lunak yang fokus menguji input dan output tanpa melihat kode sumber disebut?',
        options: [
          'White-box Testing',
          'Unit Profiling',
          'Black-box Testing',
          'Static Linting',
        ],
        correctIndex: 2,
        explanation:
            'Black-box Testing menguji kesesuaian fungsional aplikasi terhadap spesifikasi pengguna dari sisi luar.',
      ),
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222402',
        questionText:
            'Prinsip OOP yang menyembunyikan detail atribut internal class dan membatasi akses melalui getter/setter adalah?',
        options: ['Polymorphism', 'Encapsulation', 'Recursion', 'Overloading'],
        correctIndex: 1,
        explanation:
            'Encapsulation membungkus data dan method dalam satu unit serta melindungi integritas state objek.',
      ),
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222403',
        questionText:
            'Dalam arsitektur Offline-First, fungsi utama antrean sinkronisasi lokal (sync queue) adalah?',
        options: [
          'Menghapus data siswa saat offline',
          'Menyimpan perubahan lokal sementara lalu mengirimkannya saat perangkat kembali online',
          'Menonaktifkan layar login',
          'Menggantikan validasi RLS server',
        ],
        correctIndex: 1,
        explanation:
            'Sync queue menjaga transaksi yang terjadi saat terputus internet tetap aman hingga tersinkron ke server.',
      ),
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222404',
        questionText:
            'Kemampuan subclass untuk menyediakan implementasi berbeda dari method yang didefinisikan di superclass disebut?',
        options: [
          'Method Overriding (Polymorphism)',
          'Aggregation',
          'Serialization',
          'Singleton',
        ],
        correctIndex: 0,
        explanation:
            'Method overriding merupakan wujud polymorphism runtime agar subclass menyesuaikan perilaku warisan superclass.',
      ),
      UkkQuestion(
        id: '22222222-2222-4222-8222-222222222405',
        questionText:
            'Perintah Flutter untuk memeriksa peringatan analisis statis dan potensi bug kode sebelum build adalah?',
        options: [
          'flutter analyze',
          'flutter clean',
          'flutter pub cache',
          'flutter doctor --android-licenses',
        ],
        correctIndex: 0,
        explanation:
            'flutter analyze menjalankan Dart analyzer guna mendeteksi error tipe, unused import, dan pelanggaran lint.',
      ),
    ],
  };

  static List<UkkQuestion> questionsForPackage(String? packageId) {
    if (packageId != null && _questionsByPackage.containsKey(packageId)) {
      return _questionsByPackage[packageId]!;
    }
    return [
      ..._questionsByPackage[webPackageId]!,
      ..._questionsByPackage[dbPackageId]!,
    ];
  }
}
