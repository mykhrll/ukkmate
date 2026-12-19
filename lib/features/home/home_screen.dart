import 'dart:async';
import 'package:flutter/material.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/core/utils/date_formatter.dart';
import 'package:ukkmate/features/bantuan/bantuan_screen.dart';
import 'package:ukkmate/features/exam/exam_session_screen.dart';
import 'package:ukkmate/features/home/widgets/competency_card.dart';
import 'package:ukkmate/features/home/widgets/menu_card.dart';
import 'package:ukkmate/features/home/widgets/stats_card.dart';
import 'package:ukkmate/features/latihan/latihan_mandiri_screen.dart';
import 'package:ukkmate/features/materi/materi_screen.dart';
import 'package:ukkmate/features/riwayat/riwayat_screen.dart';
import 'package:ukkmate/features/tugas/tugas_screen.dart';

class HomeScreen extends StatefulWidget {
  final void Function(int index)? onNavigateTab;

  const HomeScreen({super.key, this.onNavigateTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _examResults = const [];
  int _points = 0;
  Timer? _clockTimer;
  String _currentDateTimeText = DateFormatter.getCurrentFullDateWithWib();

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _currentDateTimeText = DateFormatter.getCurrentFullDateWithWib();
      });
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadDashboardData() async {
    try {
      final profile = await BackendConfig().getCurrentProfile();
      final results = await BackendConfig().fetchExamResults();
      final computedPoints = results.fold<int>(
        0,
        (sum, item) => sum + ((item['score'] as num?)?.toInt() ?? 0) * 10,
      );
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _examResults = results;
        _points = computedPoints;
      });
    } catch (_) {
      // Keep graceful defaults when offline or unauthenticated (e.g. widget tests)
    }
  }

  int get _averageScore {
    if (_examResults.isEmpty) return 0;
    final total = _examResults.fold<int>(
      0,
      (sum, item) => sum + ((item['score'] as num?)?.toInt() ?? 0),
    );
    return (total / _examResults.length).round();
  }

  int get _totalQuestionsAnswered {
    return _examResults.fold<int>(
      0,
      (sum, item) =>
          sum +
          ((item['correct_answers'] as num?)?.toInt() ?? 0) +
          ((item['incorrect_answers'] as num?)?.toInt() ?? 0),
    );
  }

  List<CompetencyMetric> get _competencyMetrics {
    if (_examResults.isEmpty) return const [];
    final grouped = <String, List<int>>{};
    for (final item in _examResults) {
      final category = (item['category'] as String?)?.trim();
      final key = (category == null || category.isEmpty) ? 'Umum' : category;
      final score = (item['score'] as num?)?.toInt() ?? 0;
      grouped.putIfAbsent(key, () => []).add(score);
    }

    const palette = [
      AppColors.primaryBlue,
      AppColors.primaryGreen,
      AppColors.warningOrange,
    ];
    final entries = grouped.entries.take(3).toList();
    return [
      for (int i = 0; i < entries.length; i++)
        CompetencyMetric(
          title: entries[i].key,
          percent:
              (entries[i].value.reduce((a, b) => a + b) /
                  entries[i].value.length) /
              100.0,
          color: palette[i % palette.length],
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adaptiveBg(context),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 32),
              _buildHeroCard(context),
              const SizedBox(height: 32),
              _buildMenuGrid(context),
              const SizedBox(height: 32),
              StatsCard(
                averageScore: _averageScore,
                totalQuestionsAnswered: _totalQuestionsAnswered,
                completedSessions: _examResults.length,
                onMoreTap: () => _showStatsOptionsSheet(context),
              ),
              const SizedBox(height: 32),
              CompetencyCard(
                metrics: _competencyMetrics,
                onViewAll: () {
                  if (widget.onNavigateTab != null) {
                    widget.onNavigateTab!(2);
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const RiwayatScreen()),
                    );
                  }
                },
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final nama = (_profile?['nama'] as String?)?.trim();
    final displayName = (nama != null && nama.isNotEmpty)
        ? nama
        : 'Peserta UKK';
    final role = (_profile?['role'] as String?) ?? 'siswa';
    final roleLabel = role == 'guru'
        ? 'Guru Pendamping'
        : role == 'admin'
        ? 'Admin Prodi'
        : 'Siswa SMK';
    final avatarUrl = _profile?['avatar_url'] as String?;
    final ImageProvider<Object> avatar = avatarUrl != null
        ? NetworkImage(avatarUrl)
        : AssetImage(
            BackendConfig.defaultAvatarAsset(
              _profile?['jenis_kelamin'] as String?,
            ),
          );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              CircleAvatar(radius: 24, backgroundImage: avatar),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hi, $displayName',
                      style: AppTextStyles.headline3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        roleLabel,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.warningOrange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.star,
                    color: AppColors.warningOrange,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$_points pts',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.warningOrange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            InkWell(
              onTap: () => _showNotificationsSheet(context),
              borderRadius: BorderRadius.circular(24),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.adaptiveBorder(context)),
                ),
                child: Icon(
                  Icons.notifications_none,
                  size: 20,
                  color: AppColors.adaptiveTextPrimary(context),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHeroCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'UJI KOMPETENSI ${DateFormatter.currentYear}',
                  style: AppTextStyles.caption.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _currentDateTimeText,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Siap hadapi Uji Kompetensi Keahlian?',
            style: AppTextStyles.headline3.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ExamSessionScreen(),
                ),
              ).then((_) => _loadDashboardData());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primaryBlue,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Mulai Simulasi Ujian'),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuGrid(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.1,
      children: [
        MenuCard(
          title: 'Latihan\nMandiri',
          icon: Icons.edit_note,
          color: AppColors.warningOrange,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LatihanMandiriScreen()),
            ).then((_) => _loadDashboardData());
          },
        ),
        MenuCard(
          title: 'Tugas\n& PR',
          icon: Icons.assignment,
          color: AppColors.primaryBlue,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TugasScreen()),
            );
          },
        ),
        MenuCard(
          title: 'Materi &\nModul',
          icon: Icons.menu_book,
          color: AppColors.primaryGreen,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MateriScreen()),
            );
          },
        ),
        MenuCard(
          title: 'Pusat\nBantuan',
          icon: Icons.help_outline,
          color: Colors.purple,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BantuanScreen()),
            );
          },
        ),
      ],
    );
  }

  Future<void> _showNotificationsSheet(BuildContext context) async {
    List<Map<String, dynamic>> tasks = const [];
    try {
      tasks = await BackendConfig().fetchTasks();
    } catch (_) {}
    if (!context.mounted) return;
    final pendingTasks = tasks
        .where((t) => (t['status'] as String? ?? 'pending') != 'completed')
        .toList();

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.adaptiveCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Notifikasi & Pengingat UKK',
                    style: AppTextStyles.headline3.copyWith(
                      color: AppColors.adaptiveTextPrimary(ctx),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: AppColors.adaptiveTextSecondary(ctx),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (pendingTasks.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Tidak ada tugas tertunda. Tetap lanjutkan latihan mandiri CBT untuk menjaga kesiapan UKK Anda.',
                    style: AppTextStyles.bodyText2.copyWith(
                      color: AppColors.adaptiveTextSecondary(ctx),
                    ),
                  ),
                )
              else
                ...pendingTasks.take(4).map(
                  (task) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: Color(0x1A135CE2),
                      child: Icon(
                        Icons.assignment_late_outlined,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                    title: Text(
                      task['title'] as String? ?? 'Tugas UKK',
                      style: AppTextStyles.bodyText2.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.adaptiveTextPrimary(ctx),
                      ),
                    ),
                    subtitle: Text(
                      'Status: Belum selesai • Ketuk untuk buka Tugas',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.adaptiveTextSecondary(ctx),
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const TugasScreen()),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStatsOptionsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.adaptiveCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.history, color: AppColors.primaryBlue),
                title: Text(
                  'Lihat Riwayat Ujian Lengkap',
                  style: TextStyle(color: AppColors.adaptiveTextPrimary(ctx)),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  if (widget.onNavigateTab != null) {
                    widget.onNavigateTab!(2);
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const RiwayatScreen()),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.refresh, color: AppColors.primaryGreen),
                title: Text(
                  'Muat Ulang Statistik',
                  style: TextStyle(color: AppColors.adaptiveTextPrimary(ctx)),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _loadDashboardData();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
