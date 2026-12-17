import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/features/exam/exam_result_screen.dart';
import 'package:ukkmate/features/latihan/ukk_question_bank.dart';

class ExamSessionScreen extends StatefulWidget {
  final String? packageId;
  final String packageTitle;
  final String category;
  final int durationMinutes;

  const ExamSessionScreen({
    super.key,
    this.packageId,
    this.packageTitle = 'Simulasi CBT UKK RPL',
    this.category = 'Pemrograman Web',
    this.durationMinutes = 90,
  });

  @override
  State<ExamSessionScreen> createState() => _ExamSessionScreenState();
}

class _ExamSessionScreenState extends State<ExamSessionScreen> {
  List<UkkQuestion> _questions = const [];
  bool _isLoadingQuestions = true;
  int _currentQuestionIndex = 0;
  final Map<int, int> _answers = {};
  String? _examSessionId;
  late int _remainingSeconds;
  Timer? _countdownTimer;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.durationMinutes * 60;
    _questions = UkkQuestionBank.questionsForPackage(widget.packageId);
    _isLoadingQuestions = false;

    if (!kIsWeb) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      _enableSecureMode();
    }
    _initExamSession();
    _loadQuestionsFromBackend();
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

  Future<void> _loadQuestionsFromBackend() async {
    if (widget.packageId == null) return;
    try {
      final loaded = await BackendConfig().fetchPackageQuestions(
        widget.packageId,
      );
      if (!mounted || loaded.isEmpty) return;
      setState(() {
        _questions = loaded;
        _isLoadingQuestions = false;
      });
    } catch (_) {}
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
    if (_isSubmitting || _questions.isEmpty) return;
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
          question: q.questionText,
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

  Future<void> _showAttendanceQrDialog() async {
    final user = BackendConfig().currentUser;
    final profile = await BackendConfig().getCurrentProfile();
    if (!mounted) return;

    final sessionId =
        _examSessionId ??
        'local-${widget.packageId ?? 'cbt'}-${DateTime.now().millisecondsSinceEpoch}';
    final studentUid = user?.uid ?? (profile?['firebase_uid'] as String?) ?? 'offline-student';
    final studentName =
        (profile?['nama'] as String?) ?? user?.displayName ?? 'Peserta Asesi';

    final qrPayload = jsonEncode({
      'type': 'ukkmate_attendance',
      'session_id': sessionId,
      'student_uid': studentUid,
      'student_name': studentName,
      'package_title': widget.packageTitle,
      'timestamp': DateTime.now().toIso8601String(),
    });

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('QR Presensi Ujian'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: SizedBox(
                width: 200,
                height: 200,
                child: QrImageView(
                  data: qrPayload,
                  version: QrVersions.auto,
                  size: 200,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              studentName,
              style: AppTextStyles.bodyText1.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'Tunjukkan QR Code ini ke guru/pengawas lab untuk validasi kehadiran sesi CBT.',
              style: AppTextStyles.caption,
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  String _formatRemainingTime() {
    final hours = (_remainingSeconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((_remainingSeconds % 3600) ~/ 60).toString().padLeft(
      2,
      '0',
    );
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adaptiveBg(context),
      appBar: _buildAppBar(),
      body: SafeArea(
        child: _isLoadingQuestions || _questions.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : SelectionContainer.disabled(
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
      backgroundColor: AppColors.adaptiveCard(context),
      elevation: 0,
      leading: IconButton(
        icon: Icon(Icons.close, color: AppColors.adaptiveTextPrimary(context)),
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
        IconButton(
          tooltip: 'QR Presensi',
          onPressed: _showAttendanceQrDialog,
          icon: const Icon(Icons.qr_code_2, color: AppColors.primaryBlue),
        ),
        TextButton(
          onPressed: _showQuestionGrid,
          child: const Icon(Icons.grid_view, color: AppColors.primaryBlue),
        ),
      ],
    );
  }

  Widget _buildProgressIndicator() {
    return Container(
      color: AppColors.adaptiveBorder(context),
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
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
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
            current.questionText,
            style: AppTextStyles.bodyText1.copyWith(
              height: 1.5,
              fontWeight: FontWeight.w500,
              color: AppColors.adaptiveTextPrimary(context),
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
                    ? AppColors.primaryBlue.withValues(alpha: 0.12)
                    : AppColors.adaptiveCard(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primaryBlue
                      : AppColors.adaptiveBorder(context),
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
                            : AppColors.adaptiveTextPrimary(context),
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
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        border: Border(
          top: BorderSide(color: AppColors.adaptiveBorder(context)),
        ),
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
      backgroundColor: AppColors.adaptiveCard(context),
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
                                    : AppColors.adaptiveSurface(context)),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isCurrent
                                ? AppColors.primaryBlue
                                : (isAnswered
                                      ? AppColors.primaryGreen
                                      : AppColors.adaptiveBorder(context)),
                          ),
                        ),
                        child: Text(
                          '${index + 1}',
                          style: AppTextStyles.bodyText2.copyWith(
                            color: isCurrent
                                ? Colors.white
                                : (isAnswered
                                      ? AppColors.successGreenText
                                      : AppColors.adaptiveTextPrimary(context)),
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
