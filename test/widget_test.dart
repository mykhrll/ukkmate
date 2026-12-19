import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ukkmate/core/config/env_config.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/services/offline_sync_service.dart';
import 'package:ukkmate/core/services/session_cookie_service.dart';
import 'package:ukkmate/core/theme/theme_service.dart';
import 'package:ukkmate/features/bantuan/bantuan_screen.dart';
import 'package:ukkmate/features/chatbot/chatbot_screen.dart';
import 'package:ukkmate/features/exam/exam_result_screen.dart';
import 'package:ukkmate/features/exam/exam_session_screen.dart';
import 'package:ukkmate/features/guru/guru_bank_soal_screen.dart';
import 'package:ukkmate/features/guru/guru_daftar_asesi_screen.dart';
import 'package:ukkmate/features/guru/guru_dashboard_screen.dart';
import 'package:ukkmate/features/home/widgets/competency_card.dart';
import 'package:ukkmate/features/home/widgets/stats_card.dart';
import 'package:ukkmate/features/latihan/latihan_mandiri_screen.dart';
import 'package:ukkmate/features/latihan/latihan_screen.dart';
import 'package:ukkmate/features/latihan/latihan_soal_screen.dart';
import 'package:ukkmate/features/latihan/ukk_question_bank.dart';
import 'package:ukkmate/features/navigation/main_navigation.dart';
import 'package:ukkmate/features/sinkronisasi/status_sinkronisasi_screen.dart';
import 'package:ukkmate/features/splash/splash_screen.dart';
import 'package:ukkmate/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('aplikasi menampilkan splash lalu halaman login', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'has_seen_onboarding': true});

    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.text('Portal Masuk UKKMate'), findsOneWidget);
  });

  testWidgets(
    'MainNavigation menampilkan tour interaktif popup untuk pengguna baru',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({'has_seen_menu_tour': false});

      await tester.pumpWidget(const MaterialApp(home: MainNavigation()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Menu Beranda'), findsOneWidget);
      expect(find.text('PANDUAN DASAR • 1 DARI 5'), findsOneWidget);

      await tester.tap(find.text('Lanjut'));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Menu Latihan'), findsOneWidget);
      expect(find.text('PANDUAN DASAR • 2 DARI 5'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('PANDUAN DASAR • 2 DARI 5'), findsNothing);
    },
  );

  testWidgets(
    'LatihanMandiriScreen menampilkan header sub-menu standar dan elemen interaktif',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: LatihanMandiriScreen()));
      await tester.pumpAndSettle();

      expect(find.text('UKKMATE CBT'), findsOneWidget);
      expect(find.text('Latihan Mandiri'), findsOneWidget);
      expect(find.text('Tersinkron'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);

      expect(find.text('Mode Latihan Mandiri'), findsOneWidget);
      expect(find.text('Paket Soal Latihan Mandiri'), findsOneWidget);
      expect(find.text('Tips Sukses Latihan Mandiri'), findsOneWidget);
    },
  );

  test(
    'OfflineSyncService menyimpan cache dan antrean sinkronisasi persisten',
    () async {
      SharedPreferences.setMockInitialValues({});
      final sync = OfflineSyncService();

      await sync.cacheMaterials([
        {'id': 'm1', 'title': 'Materi SQL', 'category': 'RPL'},
      ]);
      await sync.enqueueOperation(
        type: 'update_task_status',
        title: 'Status Tugas #1',
        payload: {'task_id': 't1', 'status': 'completed'},
      );

      final stats = await sync.getStats();
      expect(stats.cachedMaterialsCount, 1);
      expect(stats.pendingQueueCount, 1);
      expect(EnvConfig.get('MISSING_KEY', fallback: 'ok'), 'ok');
    },
  );

  testWidgets(
    'StatusSinkronisasiScreen membaca antrean nyata dan ExamSessionScreen menghitung skor',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await OfflineSyncService().enqueueOperation(
        type: 'submit_exam_result',
        title: 'Hasil Simulasi Test',
        payload: {'package_title': 'Simulasi Test', 'score': 80},
      );

      await tester.pumpWidget(
        const MaterialApp(home: StatusSinkronisasiScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hasil Simulasi Test'), findsOneWidget);
      expect(find.text('Sinkronkan Sekarang'), findsOneWidget);

      await tester.pumpWidget(const MaterialApp(home: ExamSessionScreen()));
      await tester.pump();
      expect(find.text('Soal 1 / 10'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: ExamResultScreen(
            score: 90,
            correctAnswers: 9,
            incorrectAnswers: 1,
            totalQuestions: 10,
            isSynced: false,
            reviewItems: [
              ExamReviewItem(
                question: 'Contoh soal',
                options: ['A', 'B'],
                correctIndex: 0,
                selectedIndex: 0,
                explanation: 'Pembahasan A',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Selamat! Anda Lulus (Kompeten)'), findsOneWidget);
      await tester.ensureVisible(find.text('Lihat Pembahasan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat Pembahasan'));
      await tester.pumpAndSettle();
      expect(find.text('Pembahasan Soal'), findsOneWidget);
    },
  );

  testWidgets(
    'Prioritas 1 Minggu ke-9: StatsCard, CompetencyCard, LatihanScreen, & LatihanSoalScreen bekerja dengan bank soal dinamis',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final packages = await BackendConfig().fetchExamPackages();
      expect(packages.length, 4);

      final questions = await BackendConfig().fetchPackageQuestions(
        UkkQuestionBank.dbPackageId,
      );
      expect(questions.isNotEmpty, true);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                StatsCard(
                  averageScore: 88,
                  totalQuestionsAnswered: 15,
                  completedSessions: 3,
                ),
                CompetencyCard(
                  metrics: [
                    CompetencyMetric(
                      title: 'Basis Data & SQL',
                      percent: 0.9,
                      color: Colors.blue,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('88%'), findsOneWidget);
      expect(find.text('3 Sesi'), findsOneWidget);
      expect(find.text('Basis Data & SQL'), findsOneWidget);

      await tester.pumpWidget(const MaterialApp(home: LatihanScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Paket A: Pemrograman Web & REST API'), findsOneWidget);
      await tester.tap(find.text('TKJ'));
      await tester.pumpAndSettle();
      expect(find.text('Paket C: Administrasi Server & Jaringan TKJ'), findsOneWidget);
      expect(find.text('Paket A: Pemrograman Web & REST API'), findsNothing);

      await tester.pumpWidget(
        const MaterialApp(
          home: LatihanSoalScreen(
            packageId: UkkQuestionBank.dbPackageId,
            packageTitle: 'Paket B: SQL',
            category: 'Basis Data & SQL',
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Paket B: SQL'), findsOneWidget);
      expect(find.text('Pertanyaan #1 dari 5'), findsOneWidget);
    },
  );

  testWidgets(
    'Prioritas 2 Minggu ke-9: Portal Guru dinamis merender dashboard, daftar asesi, dan bank soal',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(
        const MaterialApp(home: GuruDashboardScreen(embedded: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Guru Pendamping UKK RPL & TKJ'), findsOneWidget);
      expect(find.text('Kelola Bank Soal'), findsOneWidget);
      await tester.ensureVisible(find.text('Rekap Nilai'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rekap Nilai'));
      await tester.pumpAndSettle();
      expect(find.text('Rekap Nilai Kelas'), findsOneWidget);
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        const MaterialApp(home: GuruDaftarAsesiScreen(embedded: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Daftar Asesi Binaan'), findsOneWidget);
      expect(find.text('Ekspor Rekap Kesiapan (CSV)'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(home: GuruBankSoalScreen(embedded: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Buat Paket Baru'), findsOneWidget);
      expect(find.text('Paket A: Pemrograman Web & REST API'), findsOneWidget);

      await tester.ensureVisible(find.text('TKJ (Jaringan)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('TKJ (Jaringan)'));
      await tester.pumpAndSettle();
      expect(
        find.text('Paket C: Administrasi Server & Jaringan TKJ'),
        findsOneWidget,
      );
      expect(find.text('Paket A: Pemrograman Web & REST API'), findsNothing);

      await tester.ensureVisible(find.text('Buat Paket Baru'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buat Paket Baru'));
      await tester.pumpAndSettle();
      expect(find.text('Buat Paket Soal Baru'), findsOneWidget);
    },
  );

  testWidgets(
    'Fase 2 & 3 Minggu ke-9: QR Presensi di ExamSessionScreen, tombol Scan di GuruDashboard, & offline attendance sync',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(
        const MaterialApp(home: GuruDashboardScreen(embedded: true)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Scan Presensi QR Asesi'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: ExamSessionScreen(
            packageId: UkkQuestionBank.dbPackageId,
            packageTitle: 'Paket B: SQL',
          ),
        ),
      );
      await tester.pump();
      expect(find.byIcon(Icons.qr_code_2), findsOneWidget);
      await tester.tap(find.byIcon(Icons.qr_code_2));
      await tester.pumpAndSettle();
      expect(find.text('QR Presensi Ujian'), findsOneWidget);
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();

      final saved = await BackendConfig().recordExamAttendance(
        sessionId: 'sesi-qr-01',
        studentUid: 'siswa-uid-01',
        studentName: 'Budi Santoso',
        packageTitle: 'Paket B: SQL',
      );
      expect(saved['student_name'], 'Budi Santoso');
      expect(saved['synced'], false);

      final history = await BackendConfig().fetchExamAttendance();
      expect(history.length, 1);
      expect(history.first['session_id'], 'sesi-qr-01');

      final queue = await OfflineSyncService().getPendingQueue();
      expect(queue.any((item) => item['type'] == 'record_attendance'), true);
    },
  );

  testWidgets(
    'Fase 4 Minggu ke-9: Jurusan siswa TKJ/RPL mengunci katalog bank soal & validasi login NIP/NISN',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await OfflineSyncService().cacheProfile({
        'id': 'stu-tkj-1',
        'nama': 'Andi TKJ',
        'role': 'siswa',
        'major': 'TKJ',
      });

      final lockedMajor = await BackendConfig().getLockedStudentMajor();
      expect(lockedMajor, 'TKJ');

      await tester.pumpWidget(const MaterialApp(home: LatihanScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Jurusan Terkunci: TKJ'), findsOneWidget);
      expect(
        find.text('Paket C: Administrasi Server & Jaringan TKJ'),
        findsOneWidget,
      );
      expect(find.text('Paket A: Pemrograman Web & REST API'), findsNothing);

      expect(
        () => BackendConfig().signInWithEmail(
          email: '198501012010011001',
          password: 'password123',
        ),
        throwsStateError,
      );
    },
  );

  test(
    'SessionCookieService menyimpan, membaca, dan menghapus sesi akun lintas platform',
    () async {
      SharedPreferences.setMockInitialValues({});
      final cookieService = SessionCookieService();

      await cookieService.saveAccountSession(
        uid: 'uid-web-01',
        role: 'guru',
        nama: 'Guru RPL',
        major: 'RPL',
      );
      final loaded = await cookieService.getAccountSession();
      expect(loaded, isNotNull);
      expect(loaded!['uid'], 'uid-web-01');
      expect(loaded['role'], 'guru');
      expect(loaded['major'], 'RPL');

      await cookieService.clearAccountSession();
      expect(await cookieService.getAccountSession(), isNull);

      await cookieService.saveLastLoginIdentifier('198501012010011001');
      expect(await cookieService.getLastLoginIdentifier(), '198501012010011001');
      await cookieService.clearLastLoginIdentifier();
      expect(await cookieService.getLastLoginIdentifier(), isNull);
    },
  );

  testWidgets(
    'Minggu ke-10: GuruBankSoalScreen & GuruDaftarAsesiScreen membuka dialog Kelola Materi, Tambah Soal, dan Kelas Baru',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(
        const MaterialApp(home: GuruBankSoalScreen(embedded: true)),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Kelola Materi Kejuruan (RPL & TKJ)'),
        findsOneWidget,
      );
      expect(find.text('Tambah Soal'), findsWidgets);

      await tester.ensureVisible(
        find.text('Kelola Materi Kejuruan (RPL & TKJ)'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kelola Materi Kejuruan (RPL & TKJ)'));
      await tester.pumpAndSettle();
      expect(find.text('Kelola Materi Kejuruan'), findsOneWidget);
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        const MaterialApp(home: GuruDaftarAsesiScreen(embedded: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kelas Baru'), findsOneWidget);
      await tester.ensureVisible(find.text('Kelas Baru'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kelas Baru'));
      await tester.pumpAndSettle();
      expect(find.text('Buat Kelas Baru'), findsOneWidget);

      await ThemeService().setThemeMode(ThemeMode.light);
      expect(ThemeService().currentMode, ThemeMode.light);
      await ThemeService().setThemeMode(ThemeMode.dark);
      expect(ThemeService().currentMode, ThemeMode.dark);
    },
  );

  testWidgets(
    'Minggu ke-11 & 12: Kelola Soal guru, Chatbot kontekstual, & mode gelap layar sub-menu',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await OfflineSyncService().cacheProfile({
        'id': 'stu-rpl-1',
        'nama': 'Rina RPL',
        'role': 'siswa',
        'major': 'RPL',
      });

      await tester.pumpWidget(
        const MaterialApp(home: GuruBankSoalScreen(embedded: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kelola Soal'), findsWidgets);
      await tester.ensureVisible(find.text('Kelola Soal').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kelola Soal').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Kelola Soal •'), findsOneWidget);
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        MaterialApp(theme: ThemeData.dark(), home: const ChatBotScreen()),
      );
      await tester.pump(const Duration(milliseconds: 500));

      await tester.enterText(
        find.byType(TextField),
        'Bagaimana progres nilai dan jurusan saya?',
      );
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Ringkasan Progres Akun Anda'), findsOneWidget);
      expect(find.textContaining('Rina RPL'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(theme: ThemeData.dark(), home: const BantuanScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.text('FAQ & Kendala Umum'), findsOneWidget);

      expect(
        BackendConfig.defaultAvatarAsset('P'),
        'assets/pp_default_perempuan.jpg',
      );
      expect(
        BackendConfig.defaultAvatarAsset('L'),
        'assets/pp_default_laki-laki.jpg',
      );

      await tester.pumpWidget(
        MaterialApp(theme: ThemeData.dark(), home: const ChatBotScreen()),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byIcon(Icons.tune));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Pengaturan Model AI Gemini'), findsOneWidget);
      await tester.tap(find.text('Selesai'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byIcon(Icons.history));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Riwayat Obrolan AI'), findsOneWidget);
    },
  );
}
