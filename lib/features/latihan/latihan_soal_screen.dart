import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/features/exam/exam_result_screen.dart';
import 'package:ukkmate/features/latihan/ukk_question_bank.dart';

class LatihanSoalScreen extends StatefulWidget {
  final String? packageId;
  final String packageTitle;
  final String category;
  final String difficulty;
  final int durationMinutes;

  const LatihanSoalScreen({
    super.key,
    this.packageId,
    this.packageTitle = 'Latihan Mandiri RPL',
    this.category = 'Pemrograman Web',
    this.difficulty = 'Tingkat Menengah',
    this.durationMinutes = 45,
  });

  @override
  State<LatihanSoalScreen> createState() => _LatihanSoalScreenState();
}

class _LatihanSoalScreenState extends State<LatihanSoalScreen> {
  List<UkkQuestion> _questions = const [];
  int _currentIndex = 0;
  final Map<int, int> _selectedAnswers = {};
  bool _showAnswer = true;
  String? _examSessionId;
  late int _remainingSeconds;
  Timer? _timer;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.durationMinutes * 60;
    _questions = UkkQuestionBank.questionsForPackage(widget.packageId);
    _startExamSession();
    _loadPackageQuestions();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingSeconds <= 1) {
        _timer?.cancel();
        _finishPractice();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadPackageQuestions() async {
    try {
      final loaded = await BackendConfig().fetchPackageQuestions(
        widget.packageId,
      );
      if (!mounted || loaded.isEmpty) return;
      setState(() => _questions = loaded);
    } catch (_) {}
  }

  Future<void> _startExamSession() async {
    try {
      _examSessionId = await BackendConfig().startExamSession();
    } catch (_) {
      // Tetap lanjutkan latihan secara lokal bila offline / belum login
    }
  }

  Future<void> _leaveExamSession() async {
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

  Future<void> _finishPractice() async {
    if (_isSubmitting || _questions.isEmpty) return;
    setState(() => _isSubmitting = true);
    _timer?.cancel();

    int correct = 0;
    int incorrect = 0;
    final reviewItems = <ExamReviewItem>[];

    for (int i = 0; i < _questions.length; i++) {
      final q = _questions[i];
      final selected = _selectedAnswers[i];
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
        builder: (_) => ExamResultScreen(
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

  String _formatTimer() {
    final mins = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final current = _questions[_currentIndex];
    final selectedAnswer = _selectedAnswers[_currentIndex];

    return Scaffold(
      backgroundColor: AppColors.adaptiveBg(context),
      appBar: AppBar(
        backgroundColor: AppColors.backgroundDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: _leaveExamSession,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.packageTitle,
              style: AppTextStyles.subtitle1.copyWith(
                color: Colors.white,
                fontSize: 14,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            Row(
              children: [
                const Icon(
                  Icons.circle,
                  color: AppColors.primaryGreen,
                  size: 6,
                ),
                const SizedBox(width: 4),
                Text(
                  'Mode Latihan & Pembahasan',
                  style: AppTextStyles.caption.copyWith(
                    color: Colors.white70,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.timer, color: Colors.white, size: 16),
                const SizedBox(width: 6),
                Text(
                  _formatTimer(),
                  style: AppTextStyles.subtitle2.copyWith(
                    color: Colors.white,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopicBar(),
                  _buildProgressBar(),
                  _buildQuestionInfo(current),
                  _buildQuestionText(current),
                  _buildAnswerOptions(current, selectedAnswer),
                  if (_showAnswer && selectedAnswer != null)
                    _buildAnswerExplanation(current, selectedAnswer),
                ],
              ),
            ),
          ),
          _buildBottomNavigation(),
        ],
      ),
    );
  }

  Widget _buildTopicBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      color: AppColors.adaptiveCard(context),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.computer,
                  color: AppColors.primaryBlue,
                  size: 14,
                ),
                const SizedBox(width: 6),
                Text(
                  widget.category,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primaryBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.warningOrange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.signal_cellular_alt,
                  color: AppColors.warningOrange,
                  size: 14,
                ),
                const SizedBox(width: 4),
                Text(
                  widget.difficulty,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.warningOrange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    final total = _questions.length;
    return Container(
      color: AppColors.adaptiveCard(context),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                '${_currentIndex + 1}/$total',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.adaptiveTextPrimary(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (_currentIndex + 1) / total,
              backgroundColor: AppColors.adaptiveBorder(context),
              color: AppColors.primaryBlue,
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionInfo(UkkQuestion current) {
    return Container(
      color: AppColors.adaptiveCard(context),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.adaptiveSurface(context),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Pertanyaan #${_currentIndex + 1} dari ${_questions.length}',
              style: AppTextStyles.caption.copyWith(
                fontSize: 11,
                fontFamily: 'monospace',
              ),
            ),
            Text(
              'Terjawab: ${_selectedAnswers.length}/${_questions.length}',
              style: AppTextStyles.caption.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionText(UkkQuestion current) {
    return Container(
      color: AppColors.adaptiveCard(context),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Text(
        current.questionText,
        style: AppTextStyles.bodyText1.copyWith(
          fontSize: 15,
          height: 1.6,
          color: AppColors.adaptiveTextPrimary(context),
        ),
      ),
    );
  }

  Widget _buildAnswerOptions(UkkQuestion current, int? selectedAnswer) {
    return Container(
      color: AppColors.adaptiveCard(context),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        children: List.generate(current.options.length, (index) {
          final isSelected = selectedAnswer == index;
          final isCorrect = index == current.correctIndex;
          final reveal = _showAnswer && selectedAnswer != null;
          final letter = String.fromCharCode(65 + index);

          Color borderColor = AppColors.adaptiveBorder(context);
          Color bgColor = AppColors.adaptiveSurface(context);
          if (reveal && isCorrect) {
            borderColor = AppColors.primaryGreen;
            bgColor = AppColors.primaryGreen.withValues(alpha: 0.16);
          } else if (reveal && isSelected && !isCorrect) {
            borderColor = AppColors.errorRed;
            bgColor = AppColors.errorRed.withValues(alpha: 0.12);
          } else if (isSelected) {
            borderColor = AppColors.primaryBlue;
            bgColor = AppColors.primaryBlue.withValues(alpha: 0.12);
          }

          return GestureDetector(
            onTap: () => setState(() => _selectedAnswers[_currentIndex] = index),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor, width: isSelected ? 2 : 1),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryBlue
                          : AppColors.adaptiveCard(context),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      letter,
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? Colors.white
                            : AppColors.adaptiveTextPrimary(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      current.options[index],
                      style: AppTextStyles.bodyText2.copyWith(
                        height: 1.4,
                        color: AppColors.adaptiveTextPrimary(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildAnswerExplanation(UkkQuestion current, int selectedAnswer) {
    final isCorrect = selectedAnswer == current.correctIndex;
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isCorrect
            ? AppColors.successGreenBg.withValues(alpha: 0.65)
            : AppColors.warningOrange.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCorrect ? AppColors.primaryGreen : AppColors.warningOrange,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isCorrect ? Icons.check_circle : Icons.info_outline,
                color: isCorrect
                    ? AppColors.successGreenText
                    : AppColors.warningOrange,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                isCorrect ? 'Jawaban Benar!' : 'Pembahasan Jawaban',
                style: AppTextStyles.subtitle2.copyWith(
                  color: isCorrect
                      ? AppColors.successGreenText
                      : AppColors.warningOrange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            current.explanation,
            style: AppTextStyles.bodyText2.copyWith(height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation() {
    final isLast = _currentIndex == _questions.length - 1;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        border: Border(
          top: BorderSide(color: AppColors.adaptiveBorder(context)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Text(
                        'Navigasi Cepat: ',
                        style: AppTextStyles.caption.copyWith(
                          fontSize: 11,
                          color: AppColors.adaptiveTextSecondary(context),
                        ),
                      ),
                      for (int i = 0; i < _questions.length; i++) ...[
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () => setState(() => _currentIndex = i),
                          child: _buildNavDot(
                            '${i + 1}',
                            i == _currentIndex,
                            _selectedAnswers.containsKey(i),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _showAnswer = !_showAnswer),
                child: Text(
                  _showAnswer ? 'Sembunyikan Info' : 'Tampilkan Info',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _currentIndex > 0
                      ? () => setState(() => _currentIndex--)
                      : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.adaptiveTextPrimary(context),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    side: BorderSide(color: AppColors.adaptiveBorder(context)),
                  ),
                  icon: const Icon(Icons.chevron_left, size: 18),
                  label: const Text(
                    'Sebelumnya',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _isSubmitting
                      ? null
                      : () {
                          if (isLast) {
                            _finishPractice();
                          } else {
                            setState(() => _currentIndex++);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isLast
                        ? AppColors.primaryGreen
                        : AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _isSubmitting
                            ? 'Menyimpan...'
                            : (isLast ? 'Selesai Latihan' : 'Selanjutnya'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        isLast ? Icons.check : Icons.chevron_right,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNavDot(String number, bool isActive, bool isAnswered) {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.primaryBlue
            : (isAnswered
                  ? AppColors.successGreenBg
                  : AppColors.adaptiveSurface(context)),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isActive
              ? AppColors.primaryBlue
              : (isAnswered
                    ? AppColors.primaryGreen
                    : AppColors.adaptiveBorder(context)),
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        number,
        style: AppTextStyles.caption.copyWith(
          color: isActive
              ? Colors.white
              : (isAnswered
                    ? AppColors.successGreenText
                    : AppColors.adaptiveTextSecondary(context)),
          fontWeight: isActive || isAnswered
              ? FontWeight.bold
              : FontWeight.normal,
          fontSize: 10,
        ),
      ),
    );
  }
}
