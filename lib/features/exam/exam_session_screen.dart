import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/features/exam/exam_result_screen.dart';

class _ExamQuestion {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  const _ExamQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });
}

class ExamSessionScreen extends StatefulWidget {
  final String packageTitle;
  final String category;

  const ExamSessionScreen({
    super.key,
    this.packageTitle = 'Simulasi CBT UKK RPL',
    this.category = 'RPL',
  });

  @override
  State<ExamSessionScreen> createState() => _ExamSessionScreenState();
}

class _ExamSessionScreenState extends State<ExamSessionScreen> {
  static const List<_ExamQuestion> _questions = [
    _ExamQuestion(
      question:
          'Dalam rekayasa perangkat lunak, apa kepanjangan dan fungsi utama pola arsitektur MVC?',
      options: [
        'Model, View, Controller — memisahkan data, tampilan, dan alur logika',
        'Module, View, Component — menggabungkan database langsung ke UI',
        'Model, Variable, Component — mengelola memori aplikasi mobile',
        'Module, Variable, Controller — mengatur routing jaringan lokal',
      ],
      correctIndex: 0,
      explanation:
          'MVC memisahkan Model (data & aturan bisnis), View (antarmuka), dan Controller (penghubung input dengan model).',
    ),
    _ExamQuestion(
      question:
          'Normalisasi basis data ke bentuk 3NF (Third Normal Form) bertujuan utama untuk?',
      options: [
        'Memperbanyak duplikasi kolom agar query lebih cepat',
        'Menghilangkan dependensi transitif antar kolom non-key',
        'Menghapus seluruh primary key dari tabel relasional',
        'Mengubah tabel relasional menjadi file teks statis',
      ],
      correctIndex: 1,
      explanation:
          '3NF memastikan setiap atribut non-key bergantung penuh hanya pada primary key, tanpa ketergantungan transitif.',
    ),
    _ExamQuestion(
      question:
          'Perintah SQL manakah yang digunakan untuk menggabungkan baris dari dua tabel hanya jika terdapat kecocokan kunci di kedua tabel?',
      options: ['LEFT JOIN', 'CROSS JOIN', 'INNER JOIN', 'UNION ALL'],
      correctIndex: 2,
      explanation:
          'INNER JOIN hanya mengembalikan baris yang memiliki pasangan nilai cocok pada kedua tabel.',
    ),
    _ExamQuestion(
      question:
          'Dalam protokol HTTP RESTful API, method yang paling tepat digunakan untuk memperbarui sebagian field pada resource tertentu adalah?',
      options: ['GET', 'DELETE', 'PATCH', 'HEAD'],
      correctIndex: 2,
      explanation:
          'PATCH digunakan untuk pembaruan parsial resource, sedangkan PUT umumnya mengganti keseluruhan resource.',
    ),
    _ExamQuestion(
      question:
          'Kode status HTTP 401 (Unauthorized) menandakan bahwa request ke server gagal karena?',
      options: [
        'Server mengalami crash internal',
        'Autentikasi/token kredensial tidak valid atau belum disertakan',
        'Halaman URL tidak ditemukan sama sekali',
        'Ukuran file upload melebihi batas server',
      ],
      correctIndex: 1,
      explanation:
          'Status 401 menunjukkan klien belum terautentikasi atau token akses yang dikirim tidak sah.',
    ),
    _ExamQuestion(
      question:
          'Mengapa kunci rahasia seperti Supabase service_role key tidak boleh disimpan di kode aplikasi Flutter?',
      options: [
        'Karena Flutter tidak mendukung tipe data String panjang',
        'Karena aplikasi client dapat didekompilasi sehingga service_role dapat membypass seluruh RLS',
        'Karena service_role hanya berjalan pada sistem operasi Linux',
        'Karena key tersebut memperbesar ukuran file APK lebih dari 100 MB',
      ],
      correctIndex: 1,
      explanation:
          'APK dapat dibongkar (reverse engineered); service_role membypass Row Level Security sehingga hanya boleh berada di server/Edge Function.',
    ),
    _ExamQuestion(
      question:
          'Pada desain jaringan TKJ, subnet mask /26 dalam notasi desimal bertitik (IPv4) adalah?',
      options: [
        '255.255.255.128',
        '255.255.255.192',
        '255.255.255.224',
        '255.255.255.240',
      ],
      correctIndex: 1,
      explanation:
          'Prefix /26 berarti 26 bit bernilai 1, sehingga oktet terakhir bernilai 128 + 64 = 192 (255.255.255.192).',
    ),
    _ExamQuestion(
      question:
          'Jenis pengujian perangkat lunak yang fokus memverifikasi input dan output aplikasi tanpa melihat struktur kode sumber disebut?',
      options: [
        'White-box Testing',
        'Unit Profiling',
        'Black-box Testing',
        'Static Code Linting',
      ],
      correctIndex: 2,
      explanation:
          'Black-box Testing menguji fungsionalitas sistem berdasarkan spesifikasi kebutuhan pengguna tanpa inspeksi implementasi internal.',
    ),
    _ExamQuestion(
      question:
          'Dalam arsitektur Offline-First, fungsi utama dari antrean sinkronisasi lokal (sync queue) adalah?',
      options: [
        'Menghapus data ujian siswa saat Wi-Fi terputus',
        'Menyimpan transaksi offline sementara dan mengirimkannya otomatis saat perangkat kembali terhubung internet',
        'Mencegah aplikasi membuka halaman login',
        'Menggantikan peran autentikasi pengguna',
      ],
      correctIndex: 1,
      explanation:
          'Sync queue menjaga agar data jawaban atau tugas yang dikerjakan saat offline tidak hilang dan tersinkron saat online.',
    ),
    _ExamQuestion(
      question:
          'Fungsi fitur Row Level Security (RLS) pada database PostgreSQL/Supabase adalah?',
      options: [
        'Mempercepat animasi UI Flutter',
        'Membatasi baris data mana yang boleh dibaca/diubah oleh pengguna berdasarkan identitas/token JWT',
        'Mengompresi aset gambar di folder assets/',
        'Menjalankan kompilasi Gradle secara paralel',
      ],
      correctIndex: 1,
      explanation:
          'RLS menegakkan kontrol akses per baris di level database berdasarkan klaim JWT pengguna.',
    ),
  ];

  int _currentQuestionIndex = 0;
  final Map<int, int> _answers = {};
  String? _examSessionId;
  int _remainingSeconds = 5400; // 90 menit
  Timer? _countdownTimer;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      _enableSecureMode();
    }
    _initExamSession();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingSeconds <= 1) {
        _countdownTimer?.cancel();
        _finishExam();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    if (!kIsWeb) {
      _disableSecureMode();
    }
    super.dispose();
  }

  Future<void> _initExamSession() async {
    try {
      _examSessionId = await BackendConfig().startExamSession();
    } catch (_) {
      // Tetap lanjutkan sesi ujian secara lokal bila offline / belum login
    }
  }

  Future<void> _abandonSessionAndExit() async {
    final sessionId = _examSessionId;
    if (sessionId != null) {
      try {
        await BackendConfig().endExamSession(
          sessionId: sessionId,
          status: 'abandoned',
        );
      } catch (_) {}
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _finishExam() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    _countdownTimer?.cancel();

    int correct = 0;
    int incorrect = 0;
    final reviewItems = <ExamReviewItem>[];

    for (int i = 0; i < _questions.length; i++) {
      final q = _questions[i];
      final selected = _answers[i];
      if (selected != null) {
        if (selected == q.correctIndex) {
          correct++;
        } else {
          incorrect++;
        }
      }
      reviewItems.add(
        ExamReviewItem(
          question: q.question,
          options: q.options,
          correctIndex: q.correctIndex,
          selectedIndex: selected,
          explanation: q.explanation,
        ),
      );
    }

    final savedResult = await BackendConfig().submitExamResult(
      sessionId: _examSessionId,
      packageTitle: widget.packageTitle,
      category: widget.category,
      correctAnswers: correct,
      incorrectAnswers: incorrect,
      totalQuestions: _questions.length,
    );

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ExamResultScreen(
          score: (savedResult['score'] as num?)?.toInt() ?? 0,
          correctAnswers: correct,
          incorrectAnswers: incorrect,
          totalQuestions: _questions.length,
          isSynced: savedResult['synced'] == true,
          reviewItems: reviewItems,
        ),
      ),
    );
  }

  void _enableSecureMode() {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
    );
    const platform = MethodChannel('com.ukkmate/security');
    platform.invokeMethod('enableSecureMode').catchError((_) {});
  }

  void _disableSecureMode() {
    const platform = MethodChannel('com.ukkmate/security');
    platform.invokeMethod('disableSecureMode').catchError((_) {});
  }

  String _formatRemainingTime() {
    final hours = (_remainingSeconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((_remainingSeconds % 3600) ~/ 60)
        .toString()
        .padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: SelectionContainer.disabled(
          child: Column(
            children: [
              _buildProgressIndicator(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildQuestionCard(),
                      const SizedBox(height: 24),
                      _buildOptions(),
                    ],
                  ),
                ),
              ),
              _buildBottomNavigation(),
            ],
          ),
        ),
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.close, color: AppColors.textPrimary),
        onPressed: _abandonSessionAndExit,
      ),
      title: Column(
        children: [
          Text(
            widget.packageTitle,
            style: AppTextStyles.bodyText1.copyWith(fontWeight: FontWeight.bold),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.timer_outlined,
                size: 14,
                color: AppColors.warningOrange,
              ),
              const SizedBox(width: 4),
              Text(
                _formatRemainingTime(),
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.warningOrange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
      centerTitle: true,
      actions: [
        TextButton(
          onPressed: _showQuestionGrid,
          child: const Icon(Icons.grid_view, color: AppColors.primaryBlue),
        ),
      ],
    );
  }

  Widget _buildProgressIndicator() {
    return Container(
      color: Colors.white,
      width: double.infinity,
      height: 4,
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: (_currentQuestionIndex + 1) / _questions.length,
        child: Container(color: AppColors.primaryBlue),
      ),
    );
  }

  Widget _buildQuestionCard() {
    final current = _questions[_currentQuestionIndex];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Soal ${_currentQuestionIndex + 1} / ${_questions.length}',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primaryBlue,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            current.question,
            style: AppTextStyles.bodyText1.copyWith(
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptions() {
    final options = _questions[_currentQuestionIndex].options;
    final selectedOption = _answers[_currentQuestionIndex];

    return Column(
      children: List.generate(options.length, (index) {
        final isSelected = selectedOption == index;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: GestureDetector(
            onTap: () {
              setState(() {
                _answers[_currentQuestionIndex] = index;
              });
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primaryBlue.withValues(alpha: 0.05)
                    : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primaryBlue
                      : AppColors.borderLight,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primaryBlue
                            : AppColors.textSecondary,
                        width: isSelected ? 6 : 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      options[index],
                      style: AppTextStyles.bodyText2.copyWith(
                        color: isSelected
                            ? AppColors.primaryBlue
                            : AppColors.textPrimary,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildBottomNavigation() {
    final isLastQuestion = _currentQuestionIndex == _questions.length - 1;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.borderLight)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          OutlinedButton(
            onPressed: _currentQuestionIndex > 0
                ? () => setState(() => _currentQuestionIndex--)
                : null,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Sebelumnya'),
          ),
          ElevatedButton(
            onPressed: _isSubmitting
                ? null
                : () {
                    if (isLastQuestion) {
                      _finishExam();
                    } else {
                      setState(() => _currentQuestionIndex++);
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: isLastQuestion
                  ? AppColors.successGreenBg
                  : AppColors.primaryBlue,
              foregroundColor: isLastQuestion
                  ? AppColors.successGreenText
                  : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              _isSubmitting
                  ? 'Menyimpan...'
                  : (isLastQuestion ? 'Selesai Ujian' : 'Selanjutnya'),
            ),
          ),
        ],
      ),
    );
  }

  void _showQuestionGrid() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Daftar Soal', style: AppTextStyles.headline3),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                  ),
                  itemCount: _questions.length,
                  itemBuilder: (context, index) {
                    final isCurrent = index == _currentQuestionIndex;
                    final isAnswered = _answers.containsKey(index);

                    return GestureDetector(
                      onTap: () {
                        setState(() => _currentQuestionIndex = index);
                        Navigator.pop(context);
                      },
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? AppColors.primaryBlue
                              : (isAnswered
                                    ? AppColors.successGreenBg
                                    : Colors.white),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isCurrent
                                ? AppColors.primaryBlue
                                : (isAnswered
                                      ? AppColors.primaryGreen
                                      : AppColors.borderLight),
                          ),
                        ),
                        child: Text(
                          '${index + 1}',
                          style: AppTextStyles.bodyText2.copyWith(
                            color: isCurrent
                                ? Colors.white
                                : (isAnswered
                                      ? AppColors.successGreenText
                                      : AppColors.textPrimary),
                            fontWeight: isCurrent || isAnswered
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
