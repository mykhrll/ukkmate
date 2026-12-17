import 'package:flutter/material.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/services/offline_sync_service.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/features/latihan/latihan_soal_screen.dart';
import 'package:ukkmate/features/latihan/ukk_question_bank.dart';

class LatihanScreen extends StatefulWidget {
  const LatihanScreen({super.key});

  @override
  State<LatihanScreen> createState() => _LatihanScreenState();
}

class _LatihanScreenState extends State<LatihanScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _packages = UkkQuestionBank.defaultPackages;
  List<Map<String, dynamic>> _results = const [];
  final Set<String> _cachedIds = {};
  Map<String, dynamic>? _profile;
  String? _lockedMajor;
  String _searchQuery = '';
  int _selectedChip = 0; // 0: Semua, 1: RPL, 2: TKJ
  int _selectedSegment = 0; // 0: Semua, 1: Tersedia Offline, 2: Selesai
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _loadCatalogData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCatalogData({bool showFeedback = false}) async {
    if (showFeedback) setState(() => _isSyncing = true);
    try {
      final packages = await BackendConfig().fetchExamPackages();
      final results = await BackendConfig().fetchExamResults();
      final profile = await BackendConfig().getCurrentProfile();
      final lockedMajor = await BackendConfig().getLockedStudentMajor();
      final cachedSet = <String>{};
      for (final pkg in packages) {
        final id = pkg['id']?.toString() ?? '';
        if (id.isNotEmpty &&
            ((pkg['is_offline_default'] == true) ||
                await OfflineSyncService().hasPackageQuestionsCached(id))) {
          cachedSet.add(id);
        }
      }
      if (!mounted) return;
      setState(() {
        _packages = packages;
        _results = results;
        _profile = profile;
        _lockedMajor = lockedMajor;
        if (lockedMajor == 'RPL') _selectedChip = 1;
        if (lockedMajor == 'TKJ') _selectedChip = 2;
        _cachedIds
          ..clear()
          ..addAll(cachedSet);
      });
      if (showFeedback) {
        _showMessage('${packages.length} paket bank soal disinkronkan.', false);
      }
    } catch (error) {
      if (showFeedback && mounted) {
        _showMessage('Sinkronisasi gagal: $error', true);
      }
    } finally {
      if (mounted && showFeedback) setState(() => _isSyncing = false);
    }
  }

  Future<void> _downloadPackage(Map<String, dynamic> pkg) async {
    final id = pkg['id']?.toString() ?? '';
    if (id.isEmpty) return;
    try {
      final count = await BackendConfig().downloadPackageForOffline(id);
      if (!mounted) return;
      setState(() => _cachedIds.add(id));
      _showMessage(
        'Paket "${pkg['title']}" ($count soal) siap dikerjakan offline.',
        false,
      );
    } catch (error) {
      if (mounted) _showMessage('Gagal mengunduh paket: $error', true);
    }
  }

  void _showMessage(String message, bool isError) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.errorRed : AppColors.primaryGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filterPackages();
    final totalQuestions = _packages.fold<int>(
      0,
      (sum, p) => sum + ((p['question_count'] as num?)?.toInt() ?? 0),
    );
    final answeredCount = _results.fold<int>(
      0,
      (sum, r) =>
          sum +
          ((r['correct_answers'] as num?)?.toInt() ?? 0) +
          ((r['incorrect_answers'] as num?)?.toInt() ?? 0),
    );
    final avgScore = _results.isEmpty
        ? 0
        : (_results.fold<int>(
                    0,
                    (sum, r) => sum + ((r['score'] as num?)?.toInt() ?? 0),
                  ) /
                  _results.length)
              .round();

    return Scaffold(
      backgroundColor: AppColors.adaptiveBg(context),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _loadCatalogData(showFeedback: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                const SizedBox(height: 24),
                _buildOfflineCard(totalQuestions),
                const SizedBox(height: 16),
                _buildStatsRow(answeredCount, totalQuestions, avgScore),
                const SizedBox(height: 24),
                _buildSearchBar(),
                const SizedBox(height: 16),
                _buildFilterChips(),
                const SizedBox(height: 16),
                _buildSegmentedTabs(),
                const SizedBox(height: 24),
                _buildListHeader(filtered.length),
                const SizedBox(height: 16),
                if (filtered.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.adaptiveCard(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.adaptiveBorder(context),
                      ),
                    ),
                    child: Text(
                      'Tidak ada paket soal yang cocok dengan filter pencarian.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption,
                    ),
                  )
                else
                  for (final pkg in filtered) ...[
                    _buildPackageCard(context, pkg),
                    const SizedBox(height: 16),
                  ],
                const SizedBox(height: 8),
                _buildTipsCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _filterPackages() {
    final query = _searchQuery.trim().toLowerCase();
    final completedTitles = _results
        .map((r) => (r['package_title'] as String? ?? '').toLowerCase())
        .toSet();

    return _packages.where((pkg) {
      final id = pkg['id']?.toString() ?? '';
      final title = (pkg['title'] as String? ?? '').toLowerCase();
      final desc = (pkg['description'] as String? ?? '').toLowerCase();
      final category = (pkg['category'] as String? ?? '').toLowerCase();
      final isTkj =
          category.contains('jaringan') || category.contains('tkj');
      final isOffline = _cachedIds.contains(id);
      final isCompleted = completedTitles.contains(title);

      final matchesChip = switch (_lockedMajor) {
        'RPL' => !isTkj,
        'TKJ' => isTkj,
        _ => switch (_selectedChip) {
          1 => !isTkj,
          2 => isTkj,
          _ => true,
        },
      };
      final matchesSegment = switch (_selectedSegment) {
        1 => isOffline,
        2 => isCompleted,
        _ => true,
      };
      final matchesQuery =
          query.isEmpty ||
          title.contains(query) ||
          desc.contains(query) ||
          category.contains(query);
      return matchesChip && matchesSegment && matchesQuery;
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
                Text('Latihan', style: AppTextStyles.headline3),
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

  Widget _buildOfflineCard(int totalQuestions) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primaryBlue,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.cloud_download, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'OFFLINE-READY CACHE',
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_cachedIds.length} Paket Siap Offline',
                        style: AppTextStyles.headline3.copyWith(
                          color: Colors.white,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$totalQuestions butir soal dari ${_packages.length} paket tersedia.',
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Cache Lokal Aktif',
                  style: AppTextStyles.caption.copyWith(color: Colors.white),
                ),
                GestureDetector(
                  onTap: _isSyncing
                      ? null
                      : () => _loadCatalogData(showFeedback: true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.sync,
                          color: AppColors.primaryBlue,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _isSyncing ? 'Menyinkronkan...' : 'Sinkronkan Bank Soal',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.primaryBlue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(int answeredCount, int totalQuestions, int avgScore) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.adaptiveCard(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.adaptiveBorder(context)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_outline,
                    color: AppColors.primaryBlue,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Soal Dikerjakan',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      '$answeredCount',
                      style: AppTextStyles.headline3.copyWith(fontSize: 18),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.adaptiveCard(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.adaptiveBorder(context)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: AppColors.successGreenBg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.verified,
                    color: AppColors.primaryGreen,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rerata Akurasi',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      '$avgScore%',
                      style: AppTextStyles.headline3.copyWith(
                        fontSize: 18,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _searchQuery = value),
        style: TextStyle(
          color: AppColors.adaptiveTextPrimary(context),
          fontSize: 14,
        ),
        decoration: InputDecoration(
          icon: const Icon(Icons.search, color: AppColors.textSecondary),
          hintText: 'Cari paket soal, elemen kompetensi...',
          hintStyle: TextStyle(
            color: AppColors.adaptiveTextSecondary(context),
            fontSize: 14,
          ),
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    if (_lockedMajor != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.infoBlueBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.lock_outline,
              size: 14,
              color: AppColors.infoBlueText,
            ),
            const SizedBox(width: 6),
            Text(
              'Jurusan Terkunci: $_lockedMajor',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.infoBlueText,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    const labels = ['Semua Jurusan', 'RPL', 'TKJ'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            ChoiceChip(
              label: Text(labels[i]),
              selected: _selectedChip == i,
              onSelected: (_) => setState(() => _selectedChip = i),
              selectedColor: AppColors.primaryBlue,
              backgroundColor: AppColors.adaptiveCard(context),
              showCheckmark: false,
              labelStyle: TextStyle(
                color: _selectedChip == i
                    ? Colors.white
                    : AppColors.adaptiveTextPrimary(context),
                fontWeight: _selectedChip == i
                    ? FontWeight.bold
                    : FontWeight.normal,
                fontSize: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: _selectedChip == i
                      ? Colors.transparent
                      : AppColors.adaptiveBorder(context),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSegmentedTabs() {
    const tabs = ['Semua', 'Tersedia Offline', 'Sudah Selesai'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: Row(
        children: [
          for (int i = 0; i < tabs.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedSegment = i),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: _selectedSegment == i
                        ? AppColors.primaryBlue
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    tabs[i],
                    style: AppTextStyles.caption.copyWith(
                      color: _selectedSegment == i
                          ? Colors.white
                          : AppColors.textSecondary,
                      fontWeight: _selectedSegment == i
                          ? FontWeight.bold
                          : FontWeight.normal,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildListHeader(int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Daftar Paket Latihan ($count)', style: AppTextStyles.headline3),
        Text(
          'Standar BNSP',
          style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildPackageCard(BuildContext context, Map<String, dynamic> pkg) {
    final id = pkg['id']?.toString() ?? '';
    final title = pkg['title'] as String? ?? 'Paket UKK';
    final desc = pkg['description'] as String? ?? '';
    final category = pkg['category'] as String? ?? 'RPL';
    final difficulty = pkg['difficulty'] as String? ?? 'Menengah';
    final questionCount = (pkg['question_count'] as num?)?.toInt() ?? 5;
    final durationMinutes = (pkg['duration_minutes'] as num?)?.toInt() ?? 45;
    final isOffline = _cachedIds.contains(id);

    final matchingResult = _results.where(
      (r) => (r['package_title'] as String? ?? '') == title,
    );
    final latestScore = matchingResult.isNotEmpty
        ? '${(matchingResult.first['score'] as num?)?.toInt() ?? 0}%'
        : null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildSmallBadge(
                category,
                AppColors.primaryBlue.withValues(alpha: 0.1),
                AppColors.primaryBlue,
              ),
              const SizedBox(width: 8),
              _buildSmallBadge(
                difficulty,
                AppColors.warningOrange.withValues(alpha: 0.1),
                AppColors.warningOrange,
              ),
              const Spacer(),
              Icon(
                isOffline ? Icons.offline_pin : Icons.cloud_queue,
                color: isOffline
                    ? AppColors.primaryGreen
                    : AppColors.textSecondary,
                size: 18,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(title, style: AppTextStyles.headline3.copyWith(fontSize: 16)),
          const SizedBox(height: 6),
          Text(
            desc,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.adaptiveSurface(context),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.adaptiveBorder(context)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatInfo('Jumlah', '$questionCount Soal'),
                _buildStatInfo('Durasi', '$durationMinutes Menit'),
                _buildStatInfo(
                  'Nilai Terakhir',
                  latestScore ?? '-',
                  isGreen: latestScore != null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () => _downloadPackage(pkg),
                icon: Icon(
                  isOffline ? Icons.check_circle_outline : Icons.download,
                  size: 16,
                ),
                label: Text(isOffline ? 'Tersimpan Offline' : 'Unduh Paket'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LatihanSoalScreen(
                        packageId: id,
                        packageTitle: title,
                        category: category,
                        difficulty: difficulty,
                        durationMinutes: durationMinutes,
                      ),
                    ),
                  ).then((_) => _loadCatalogData());
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Row(
                  children: [
                    Text(
                      'Mulai Kerjakan',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(width: 6),
                    Icon(Icons.arrow_forward, size: 16),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSmallBadge(String text, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: AppTextStyles.caption.copyWith(
          color: textColor,
          fontWeight: FontWeight.bold,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _buildStatInfo(String label, String value, {bool isGreen = false}) {
    return Column(
      children: [
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textSecondary,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTextStyles.headline3.copyWith(
            fontSize: 13,
            color: isGreen
                ? AppColors.primaryGreen
                : AppColors.adaptiveTextPrimary(context),
          ),
        ),
      ],
    );
  }

  Widget _buildTipsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryGreen.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: AppColors.primaryGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lightbulb_outline, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tips UKK Harian',
                  style: AppTextStyles.bodyText.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Kerjakan simulasi waktu nyata agar terbiasa mengelola waktu saat asesmen BNSP!',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
