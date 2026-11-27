import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ukkmate/core/config/env_config.dart';
import 'package:ukkmate/core/services/offline_sync_service.dart';
import 'package:ukkmate/features/exam/exam_result_screen.dart';
import 'package:ukkmate/features/exam/exam_session_screen.dart';
import 'package:ukkmate/features/latihan/latihan_mandiri_screen.dart';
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
      await tester.pumpAndSettle();

      expect(find.text('Menu Beranda'), findsOneWidget);
      expect(find.text('PANDUAN DASAR • 1 DARI 5'), findsOneWidget);

      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      expect(find.text('Menu Latihan'), findsOneWidget);
      expect(find.text('PANDUAN DASAR • 2 DARI 5'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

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
}
