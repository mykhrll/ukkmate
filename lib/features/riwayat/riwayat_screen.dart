import 'package:flutter/material.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:ukkmate/core/constants/app_version.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/core/utils/date_formatter.dart';

class RiwayatScreen extends StatefulWidget {
  const RiwayatScreen({super.key});

  @override
  State<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends State<RiwayatScreen> {
  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _results = const [];
  bool _isLoading = true;
  int _selectedPeriod = 0;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    try {
      final profile = await BackendConfig().getCurrentProfile();
      final results = await BackendConfig().fetchExamResults();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _results = results;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filterResultsByPeriod();
    final highestScore = filtered.isEmpty
        ? 0
        : filtered
              .map((r) => (r['score'] as num?)?.toInt() ?? 0)
              .reduce((a, b) => a > b ? a : b);
    final avgScore = filtered.isEmpty
        ? 0
        : (filtered.fold<int>(
                    0,
                    (sum, r) => sum + ((r['score'] as num?)?.toInt() ?? 0),
                  ) /
                  filtered.length)
              .round();

    return Scaffold(
      backgroundColor: AppColors.adaptiveBg(context),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadHistory,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                const SizedBox(height: 16),
                _buildSyncBanner(),
                const SizedBox(height: 24),
                _buildPortofolioSection(),
                const SizedBox(height: 24),
                _buildTabs(),
                const SizedBox(height: 24),
                _buildBigBlueCard(highestScore, avgScore, filtered.length),
                const SizedBox(height: 24),
                _buildHistoryList(filtered),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _filterResultsByPeriod() {
    if (_selectedPeriod != 0) return _results;
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    return _results.where((item) {
      final dt = DateTime.tryParse(item['created_at']?.toString() ?? '');
      return dt == null || dt.isAfter(cutoff);
    }).toList();
  }

  Widget _buildHeader(BuildContext context) {
    final canPop = Navigator.canPop(context);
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
        Row(
          children: [
            if (canPop) ...[
              IconButton(
                icon: Icon(
                  Icons.arrow_back,
                  color: AppColors.adaptiveTextPrimary(context),
                ),
                onPressed: () => Navigator.pop(context),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 10),
            ],
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/logo.jpeg',
                width: 36,
                height: 36,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'UKKMATE CBT',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primaryBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text('Riwayat', style: AppTextStyles.headline3),
              ],
            ),
          ],
        ),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.successGreenBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.circle,
                    color: AppColors.successGreenText,
                    size: 8,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Tersinkron',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.successGreenText,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            CircleAvatar(radius: 18, backgroundImage: avatar),
          ],
        ),
      ],
    );
  }

  Widget _buildSyncBanner() {
    final pending = _results.where((r) => r['synced'] == false).length;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: Row(
        children: [
          Icon(
            pending == 0 ? Icons.cloud_done : Icons.cloud_upload,
            color: pending == 0
                ? AppColors.primaryGreen
                : AppColors.warningOrange,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              pending == 0
                  ? 'Riwayat ujian tersinkron dengan server & cache lokal'
                  : '$pending hasil ujian tersimpan lokal menunggu sinkronisasi',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.successGreenBg,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              'v${AppVersion.name}',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.successGreenText,
                fontWeight: FontWeight.bold,
                fontSize: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortofolioSection() {
    final nama = (_profile?['nama'] as String?)?.trim();
    final nisn = (_profile?['nisn'] as String?)?.trim();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PORTOFOLIO ASESMEN UKK',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.primaryBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                (nama != null && nama.isNotEmpty) ? nama : 'Peserta UKK',
                style: AppTextStyles.headline3,
              ),
              const SizedBox(height: 4),
              Text(
                'NISN: ${(nisn != null && nisn.isNotEmpty) ? nisn : '-'} • ${DateFormatter.currentAcademicYear}',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _loadHistory,
          icon: const Icon(Icons.refresh, color: AppColors.primaryBlue),
        ),
      ],
    );
  }

  Widget _buildTabs() {
    const labels = ['30 Hari Terakhir', 'Semua Sesi'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (int i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedPeriod = i),
                child: _buildTabItem(labels[i], _selectedPeriod == i),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTabItem(String title, bool isSelected) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.adaptiveCard(context)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ]
            : [],
      ),
      alignment: Alignment.center,
      child: Text(
        title,
        style: AppTextStyles.caption.copyWith(
          color: isSelected ? AppColors.primaryBlue : AppColors.textSecondary,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _buildBigBlueCard(int highestScore, int avgScore, int sessionCount) {
    final isKompeten = avgScore >= 75;
    final statusHeadline = sessionCount == 0
        ? 'BELUM ADA SESI'
        : isKompeten
        ? 'SIAP UJIAN'
        : 'PERLU LATIHAN';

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
              Row(
                children: [
                  const Icon(Icons.verified, color: Colors.white, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Standar LSP - P1 BNSP',
                    style: AppTextStyles.caption.copyWith(color: Colors.white),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Rata-rata: $avgScore',
                  style: AppTextStyles.caption.copyWith(
                    color: Colors.white,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Status Proyeksi Kelulusan',
            style: AppTextStyles.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                statusHeadline,
                style: AppTextStyles.headline3.copyWith(
                  color: Colors.white,
                  fontSize: 22,
                ),
              ),
              if (sessionCount > 0) ...[
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isKompeten
                        ? AppColors.primaryGreen
                        : AppColors.warningOrange,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    isKompeten ? 'KOMPETEN' : 'REMEDIAL',
                    style: AppTextStyles.caption.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Skor Tertinggi',
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$highestScore / 100',
                        style: AppTextStyles.headline3.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sesi CBT Selesai',
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$sessionCount Ujian',
                        style: AppTextStyles.headline3.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (sessionCount > 0) ...[
            const SizedBox(height: 16),
            LinearPercentIndicator(
              padding: EdgeInsets.zero,
              lineHeight: 6,
              percent: (avgScore / 100).clamp(0.0, 1.0),
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              progressColor: Colors.white,
              barRadius: const Radius.circular(3),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmDeleteResult(Map<String, dynamic> item) async {
    final id = item['id']?.toString() ?? '';
    final title = item['package_title'] as String? ?? 'Simulasi UKK';
    final synced = item['synced'] != false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.adaptiveCard(ctx),
        title: Text('Hapus Riwayat Ujian?', style: AppTextStyles.headline3),
        content: Text(
          'Riwayat "$title" akan dihapus dari akun Anda dan juga tidak lagi tampil di Portal Guru.',
          style: AppTextStyles.bodyText.copyWith(
            color: AppColors.adaptiveTextSecondary(ctx),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || id.isEmpty) return;
    try {
      await BackendConfig().deleteExamResult(id: id, synced: synced);
      if (!mounted) return;
      await _loadHistory();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Riwayat ujian berhasil dihapus.'),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus riwayat: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _confirmClearAllResults() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.adaptiveCard(ctx),
        title: Text('Hapus Semua Riwayat?', style: AppTextStyles.headline3),
        content: Text(
          'Seluruh riwayat simulasi ujian Anda akan dihapus dari server dan cache lokal, serta tidak lagi tampil di Portal Guru.',
          style: AppTextStyles.bodyText.copyWith(
            color: AppColors.adaptiveTextSecondary(ctx),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await BackendConfig().clearAllExamResults();
      if (!mounted) return;
      await _loadHistory();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Semua riwayat ujian berhasil dihapus.'),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus semua riwayat: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Widget _buildHistoryList(List<Map<String, dynamic>> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Riwayat Ujian Terakhir',
              style: AppTextStyles.headline3.copyWith(fontSize: 16),
            ),
            Row(
              children: [
                Text(
                  '${items.length} Total',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (items.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: _confirmClearAllResults,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.delete_sweep_outlined, size: 16),
                    label: const Text(
                      'Hapus Semua',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_isLoading)
          const Center(child: CircularProgressIndicator())
        else if (items.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.adaptiveCard(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.adaptiveBorder(context)),
            ),
            child: Text(
              'Belum ada riwayat simulasi ujian tersimpan. Mulai simulasi CBT dari Beranda untuk mencatat skor Anda.',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          )
        else
          for (int i = 0; i < items.length; i++) ...[
            _buildHistoryItem(items.length - i, items[i]),
            const SizedBox(height: 12),
          ],
      ],
    );
  }

  Widget _buildHistoryItem(int number, Map<String, dynamic> item) {
    final title = item['package_title'] as String? ?? 'Simulasi UKK';
    final category = item['category'] as String? ?? 'RPL';
    final score = (item['score'] as num?)?.toInt() ?? 0;
    final total = (item['total_questions'] as num?)?.toInt() ?? 0;
    final correct = (item['correct_answers'] as num?)?.toInt() ?? 0;
    final passed = item['passed'] as bool? ?? (score >= 75);
    final synced = item['synced'] != false;
    final createdAt = DateTime.tryParse(item['created_at']?.toString() ?? '');
    final dateText = createdAt == null
        ? 'Hari ini'
        : DateFormatter.formatShortDate(createdAt.toLocal());

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '#$number',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primaryBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.bodyText.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$dateText • $category • $correct/$total benar',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              RichText(
                text: TextSpan(
                  text: '$score',
                  style: AppTextStyles.headline3.copyWith(
                    color: passed
                        ? AppColors.primaryBlue
                        : AppColors.warningOrange,
                    fontSize: 20,
                  ),
                  children: [
                    TextSpan(
                      text: ' / 100',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: passed
                      ? AppColors.successGreenBg
                      : AppColors.warningOrange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  passed ? 'KOMPETEN' : 'PERLU LATIHAN',
                  style: AppTextStyles.caption.copyWith(
                    color: passed
                        ? AppColors.successGreenText
                        : AppColors.warningOrange,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                synced ? Icons.cloud_done_outlined : Icons.schedule,
                color: synced
                    ? AppColors.primaryGreen
                    : AppColors.warningOrange,
                size: 14,
              ),
              const SizedBox(width: 4),
              Text(
                synced ? 'Tersinkron' : 'Antrean Offline',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => _confirmDeleteResult(item),
                tooltip: 'Hapus riwayat ini',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                  size: 20,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
