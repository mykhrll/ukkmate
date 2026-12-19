import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/core/widgets/user_avatar_badge.dart';
import 'package:ukkmate/features/materi/materi_detail_screen.dart';

class MateriScreen extends StatefulWidget {
  const MateriScreen({super.key});

  @override
  State<MateriScreen> createState() => _MateriScreenState();
}

class _MateriScreenState extends State<MateriScreen> {
  static const String _savedKey = 'ukkmate_saved_materials';
  static const String _completedKey = 'ukkmate_completed_materials';

  late Future<List<Map<String, dynamic>>> _materialsFuture;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'Semua';
  String _sortMode = 'newest'; // newest | oldest | title
  bool _onlyWithFile = false;
  bool _onlySaved = false;
  String? _lockedMajor;
  Set<String> _savedIds = <String>{};
  Set<String> _completedIds = <String>{};

  @override
  void initState() {
    super.initState();
    _materialsFuture = BackendConfig().fetchMaterials();
    _loadLockedMajor();
    _loadLocalPrefs();
  }

  Future<void> _loadLocalPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _savedIds = (prefs.getStringList(_savedKey) ?? const []).toSet();
      _completedIds = (prefs.getStringList(_completedKey) ?? const []).toSet();
    });
  }

  Future<void> _toggleBookmark(String id) async {
    if (id.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_savedIds.contains(id)) {
        _savedIds.remove(id);
      } else {
        _savedIds.add(id);
      }
    });
    await prefs.setStringList(_savedKey, _savedIds.toList());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _savedIds.contains(id)
              ? 'Materi disimpan ke daftar bookmark.'
              : 'Materi dihapus dari daftar bookmark.',
        ),
        action: _savedIds.contains(id)
            ? SnackBarAction(
                label: 'Lihat',
                onPressed: () {
                  if (mounted) setState(() => _onlySaved = true);
                },
              )
            : null,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _toggleComplete(String id) async {
    if (id.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_completedIds.contains(id)) {
        _completedIds.remove(id);
      } else {
        _completedIds.add(id);
      }
    });
    await prefs.setStringList(_completedKey, _completedIds.toList());
  }

  void _openMaterialDetail(Map<String, dynamic> material) {
    final id = material['id']?.toString() ?? material['title']?.toString() ?? '';
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MateriDetailScreen(
          material: material,
          isBookmarked: _savedIds.contains(id),
          isCompleted: _completedIds.contains(id),
          onToggleBookmark: () => _toggleBookmark(id),
          onToggleComplete: () => _toggleComplete(id),
        ),
      ),
    );
  }

  Future<void> _loadLockedMajor() async {
    final major = await BackendConfig().getLockedStudentMajor();
    if (!mounted || major == null) return;
    setState(() => _lockedMajor = major);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refreshMaterials() async {
    setState(() => _materialsFuture = BackendConfig().fetchMaterials());
    await _materialsFuture;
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
              _buildHeader(context),
              const SizedBox(height: 24),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _materialsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Column(
                      children: [
                        Text('Materi gagal dimuat: ${snapshot.error}'),
                        TextButton(
                          onPressed: _refreshMaterials,
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    );
                  }
                  final materials = snapshot.data ?? const [];
                  final query = _searchQuery.trim().toLowerCase();
                  final filteredMaterials = materials.where((material) {
                    final title = (material['title'] as String? ?? '')
                        .toLowerCase();
                    final content = (material['content'] as String? ?? '')
                        .toLowerCase();
                    final category =
                        (material['category'] as String? ?? 'Umum');
                    final lowerCat = category.toLowerCase();
                    final isTkj =
                        lowerCat.contains('jaringan') ||
                        lowerCat.contains('tkj');
                    final matchesMajor = switch (_lockedMajor) {
                      'RPL' => !isTkj,
                      'TKJ' => isTkj,
                      _ => true,
                    };
                    final matchesCategory =
                        _selectedCategory == 'Semua' ||
                        category.toLowerCase().contains(
                          _selectedCategory.toLowerCase(),
                        );
                    final matchesQuery =
                        query.isEmpty ||
                        title.contains(query) ||
                        content.contains(query) ||
                        category.toLowerCase().contains(query);
                    final hasFile =
                        (material['link'] as String?)?.isNotEmpty == true;
                    final id =
                        material['id']?.toString() ??
                        material['title']?.toString() ??
                        '';
                    final isSaved = _savedIds.contains(id);
                    return matchesMajor &&
                        matchesCategory &&
                        matchesQuery &&
                        (!_onlyWithFile || hasFile) &&
                        (!_onlySaved || isSaved);
                  }).toList();
                  filteredMaterials.sort((a, b) {
                    if (_sortMode == 'title') {
                      return (a['title'] as String? ?? '')
                          .toLowerCase()
                          .compareTo((b['title'] as String? ?? '').toLowerCase());
                    }
                    if (_sortMode == 'oldest') {
                      return (a['created_at']?.toString() ?? '')
                          .compareTo(b['created_at']?.toString() ?? '');
                    }
                    return (b['created_at']?.toString() ?? '')
                        .compareTo(a['created_at']?.toString() ?? '');
                  });
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProgressCard(materials.length),
                      const SizedBox(height: 24),
                      _buildSearchBar(),
                      const SizedBox(height: 16),
                      _buildCategoryChips(),
                      const SizedBox(height: 24),
                      _buildListHeader(filteredMaterials.length),
                      const SizedBox(height: 16),
                      if (filteredMaterials.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Text(
                              materials.isEmpty
                                  ? 'Belum ada materi yang diterbitkan.'
                                  : 'Tidak ada materi yang sesuai pencarian/filter.',
                            ),
                          ),
                        )
                      else
                        for (final material in filteredMaterials) ...[
                          Builder(
                            builder: (_) {
                              final id =
                                  material['id']?.toString() ??
                                  material['title']?.toString() ??
                                  '';
                              final isSaved = _savedIds.contains(id);
                              final isCompleted = _completedIds.contains(id);
                              return _buildMateriCard(
                                material['title'] as String? ?? 'Materi',
                                material['content'] as String? ?? '',
                                material['category'] as String? ?? 'Umum',
                                'Supabase',
                                isCompleted ? 100 : 0,
                                isCompleted
                                    ? 'Sudah selesai dipelajari'
                                    : 'Progres belajar belum dicatat',
                                'Buka Materi',
                                isCompleted
                                    ? AppColors.primaryGreen
                                    : AppColors.primaryBlue,
                                isCompleted: isCompleted,
                                isBookmarked: isSaved,
                                onToggleBookmark: () => _toggleBookmark(id),
                                onPressed: () => _openMaterialDetail(material),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                      const SizedBox(height: 24),
                      _buildPremiumCard(),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            IconButton(
              icon: Icon(
                Icons.arrow_back,
                color: AppColors.adaptiveTextPrimary(context),
              ),
              onPressed: () => Navigator.pop(context),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 12),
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
                Text('Materi', style: AppTextStyles.headline3),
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
            const UserAvatarBadge(radius: 18),
          ],
        ),
      ],
    );
  }

  Widget _buildProgressCard(int materialCount) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.menu_book_outlined, color: Colors.white, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '$materialCount materi tersedia',
              style: AppTextStyles.headline3.copyWith(color: Colors.white),
            ),
          ),
          const Icon(Icons.cloud_done_outlined, color: Colors.white),
        ],
      ),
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
          hintText: 'Cari judul materi, topik...',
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
              : IconButton(
                  icon: Icon(
                    Icons.tune,
                    color: _onlyWithFile || _sortMode != 'newest'
                        ? AppColors.primaryBlue
                        : AppColors.textSecondary,
                  ),
                  tooltip: 'Filter & Urutkan Materi',
                  onPressed: _showFilterSheet,
                ),
        ),
      ),
    );
  }

  Widget _buildCategoryChips() {
    final bookmarkChip = ChoiceChip(
      avatar: Icon(
        _onlySaved ? Icons.bookmark : Icons.bookmark_border,
        size: 16,
        color: _onlySaved ? Colors.white : AppColors.primaryBlue,
      ),
      label: Text('Tersimpan (${_savedIds.length})'),
      selected: _onlySaved,
      onSelected: (val) => setState(() => _onlySaved = val),
      selectedColor: AppColors.primaryBlue,
      backgroundColor: AppColors.adaptiveCard(context),
      showCheckmark: false,
      labelStyle: TextStyle(
        color: _onlySaved
            ? Colors.white
            : AppColors.adaptiveTextPrimary(context),
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: _onlySaved
              ? Colors.transparent
              : AppColors.adaptiveBorder(context),
        ),
      ),
    );

    if (_lockedMajor != null) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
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
          ),
          bookmarkChip,
        ],
      );
    }

    const categories = ['Semua', 'RPL', 'TKJ'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < categories.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            ChoiceChip(
              label: Text(categories[i]),
              selected: _selectedCategory == categories[i] && !_onlySaved,
              onSelected: (_) {
                setState(() {
                  _onlySaved = false;
                  _selectedCategory = categories[i];
                });
              },
              selectedColor: AppColors.primaryBlue,
              backgroundColor: AppColors.adaptiveCard(context),
              showCheckmark: false,
              labelStyle: TextStyle(
                color: _selectedCategory == categories[i] && !_onlySaved
                    ? Colors.white
                    : AppColors.adaptiveTextPrimary(context),
                fontWeight: _selectedCategory == categories[i] && !_onlySaved
                    ? FontWeight.bold
                    : FontWeight.normal,
                fontSize: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: _selectedCategory == categories[i] && !_onlySaved
                      ? Colors.transparent
                      : AppColors.adaptiveBorder(context),
                ),
              ),
            ),
          ],
          const SizedBox(width: 8),
          bookmarkChip,
        ],
      ),
    );
  }

  Widget _buildListHeader(int materialCount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(
              'Modul Pembelajaran',
              style: AppTextStyles.headline3.copyWith(fontSize: 16),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$materialCount Materi',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.primaryBlue,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
        InkWell(
          onTap: _showFilterSheet,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              children: [
                Icon(
                  Icons.sort,
                  color: AppColors.adaptiveTextSecondary(context),
                  size: 14,
                ),
                const SizedBox(width: 4),
                Text(
                  switch (_sortMode) {
                    'oldest' => 'Terlama',
                    'title' => 'Judul A-Z',
                    _ => 'Terbaru',
                  },
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.adaptiveTextSecondary(context),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMateriCard(
    String title,
    String desc,
    String badge1,
    String badge2,
    int progressPercent,
    String progressText,
    String buttonText,
    Color buttonColor, {
    bool isBaru = false,
    bool isCompleted = false,
    bool isBookmarked = false,
    VoidCallback? onToggleBookmark,
    VoidCallback? onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(16),
      child: Container(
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
                Flexible(
                  child: _buildSmallBadge(
                    badge1,
                    AppColors.primaryBlue.withValues(alpha: 0.12),
                    AppColors.primaryBlue,
                  ),
                ),
                const SizedBox(width: 8),
                _buildSmallBadge(
                  badge2,
                  AppColors.warningOrange.withValues(alpha: 0.12),
                  AppColors.warningOrange,
                ),
                if (isBaru) ...[
                  const SizedBox(width: 8),
                  _buildSmallBadge(
                    'Baru',
                    AppColors.primaryGreen,
                    Colors.white,
                    filled: true,
                  ),
                ],
                const Spacer(),
                IconButton(
                  onPressed: onToggleBookmark,
                  tooltip: isBookmarked
                      ? 'Hapus dari Tersimpan'
                      : 'Simpan Materi',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: Icon(
                    isBookmarked
                        ? Icons.bookmark
                        : (isCompleted
                              ? Icons.check_circle
                              : Icons.bookmark_border),
                    color: isBookmarked
                        ? AppColors.primaryBlue
                        : (isCompleted
                              ? AppColors.primaryGreen
                              : AppColors.adaptiveTextSecondary(context)),
                    size: 22,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: AppTextStyles.headline3.copyWith(
                fontSize: 16,
                color: AppColors.adaptiveTextPrimary(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              desc,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.adaptiveTextSecondary(context),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.adaptiveSurface(context),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.adaptiveBorder(context)),
              ),
              child: Row(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 36,
                        height: 36,
                        child: CircularProgressIndicator(
                          value: progressPercent / 100,
                          backgroundColor: AppColors.adaptiveBorder(context),
                          color: isCompleted
                              ? AppColors.primaryGreen
                              : AppColors.primaryBlue,
                          strokeWidth: 4,
                        ),
                      ),
                      Text(
                        '$progressPercent%',
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                          color: isCompleted
                              ? AppColors.primaryGreen
                              : AppColors.adaptiveTextPrimary(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isCompleted ? 'Modul Selesai' : 'Progres Belajar',
                          style: AppTextStyles.caption.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.adaptiveTextPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          progressText,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.adaptiveTextSecondary(context),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: onPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: buttonColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      buttonText,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSmallBadge(
    String text,
    Color bgColor,
    Color textColor, {
    bool filled = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? textColor : bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: AppTextStyles.caption.copyWith(
          color: filled ? Colors.white : textColor,
          fontWeight: FontWeight.bold,
          fontSize: 10,
        ),
      ),
    );
  }

  Future<void> _showFilterSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.adaptiveCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Filter & Urutkan Materi',
                  style: AppTextStyles.headline3.copyWith(
                    color: AppColors.adaptiveTextPrimary(ctx),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Terbaru'),
                      selected: _sortMode == 'newest',
                      onSelected: (_) {
                        setState(() => _sortMode = 'newest');
                        setSheetState(() {});
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Terlama'),
                      selected: _sortMode == 'oldest',
                      onSelected: (_) {
                        setState(() => _sortMode = 'oldest');
                        setSheetState(() {});
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Judul A-Z'),
                      selected: _sortMode == 'title',
                      onSelected: (_) {
                        setState(() => _sortMode = 'title');
                        setSheetState(() {});
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Hanya materi dengan berkas/tautan',
                    style: AppTextStyles.bodyText2.copyWith(
                      color: AppColors.adaptiveTextPrimary(ctx),
                    ),
                  ),
                  value: _onlyWithFile,
                  onChanged: (val) {
                    setState(() => _onlyWithFile = val);
                    setSheetState(() {});
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Hanya materi tersimpan (Bookmark)',
                    style: AppTextStyles.bodyText2.copyWith(
                      color: AppColors.adaptiveTextPrimary(ctx),
                    ),
                  ),
                  value: _onlySaved,
                  onChanged: (val) {
                    setState(() => _onlySaved = val);
                    setSheetState(() {});
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPremiumCard() {
    return InkWell(
      onTap: () {
        showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Akses Modul UKKMate'),
            content: const Text(
              'Seluruh modul pembelajaran, video tutorial, dan bank soal UKK RPL/TKJ di UKKMate dapat diakses gratis oleh siswa terdaftar.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.warningOrange.withValues(alpha: 0.1),
            AppColors.warningOrange.withValues(alpha: 0.2),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.warningOrange.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: AppColors.warningOrange,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.star, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Akses Modul Premium',
                  style: AppTextStyles.bodyText.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.adaptiveTextPrimary(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Upgrade untuk mendapatkan video tutorial eksklusif dan bedah soal UKK.',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.adaptiveTextSecondary(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}
