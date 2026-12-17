import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/core/widgets/user_avatar_badge.dart';
import 'package:ukkmate/features/guru/guru_daftar_asesi_screen.dart';
import 'package:ukkmate/features/guru/guru_dashboard_screen.dart';
import 'package:ukkmate/features/latihan/latihan_soal_screen.dart';
import 'package:ukkmate/features/latihan/ukk_question_bank.dart';

class GuruBankSoalScreen extends StatefulWidget {
  final bool embedded;
  const GuruBankSoalScreen({super.key, this.embedded = false});

  @override
  State<GuruBankSoalScreen> createState() => _GuruBankSoalScreenState();
}

class _GuruBankSoalScreenState extends State<GuruBankSoalScreen> {
  List<Map<String, dynamic>> _packages = UkkQuestionBank.defaultPackages;
  int _selectedFilter = 0; // 0: Semua Modul, 1: RPL, 2: TKJ
  int _selectedTimer = 1; // 0: 60m, 1: 90m, 2: 120m
  bool _targetRpl1 = true;
  bool _targetRpl2 = true;
  bool _randomizeQuestions = true;
  bool _offlineEncryption = true;

  @override
  void initState() {
    super.initState();
    _loadPackages();
  }

  Future<void> _loadPackages({bool showFeedback = false}) async {
    try {
      final packages = await BackendConfig().fetchExamPackages();
      if (!mounted) return;
      setState(() => _packages = packages);
      if (showFeedback) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${packages.length} paket bank soal disinkronkan.'),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    } catch (error) {
      if (showFeedback && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sinkronisasi gagal: $error'),
            backgroundColor: AppColors.errorRed,
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredPackages {
    return _packages.where((pkg) {
      final category = (pkg['category'] as String? ?? '').toLowerCase();
      final isTkj =
          category.contains('jaringan') || category.contains('tkj');
      return switch (_selectedFilter) {
        1 => !isTkj,
        2 => isTkj,
        _ => true,
      };
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredPackages;
    final totalQuestions = _packages.fold<int>(
      0,
      (sum, p) => sum + ((p['question_count'] as num?)?.toInt() ?? 0),
    );

    return Scaffold(
      backgroundColor: AppColors.adaptiveBg(context),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _loadPackages(showFeedback: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                _buildTopHeroCard(totalQuestions),
                _buildFilterChips(),
                const SizedBox(height: 16),
                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.adaptiveCard(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.adaptiveBorder(context),
                        ),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.quiz_outlined,
                            size: 36,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Belum ada paket soal di kategori ini.',
                            style: AppTextStyles.subtitle2,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Klik "Buat Paket Baru" untuk membuat paket ujian lalu tambahkan butir soalnya.',
                            style: AppTextStyles.caption,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final pkg in filtered) ...[
                    _buildPackageCard(pkg),
                    const SizedBox(height: 16),
                  ],
                const SizedBox(height: 4),
                _buildDistribusiLabCard(),
                const SizedBox(height: 16),
                _buildRubrikBanner(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: widget.embedded ? null : _buildBottomNav(context),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: const BoxDecoration(color: AppColors.primaryBlue),
      child: Row(
        children: [
          if (!widget.embedded)
            IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
              onPressed: () => Navigator.pop(context),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          const SizedBox(width: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'assets/logo.jpeg',
              width: 32,
              height: 32,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Portal Guru Pendamping',
                  style: AppTextStyles.subtitle1.copyWith(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Bank Soal & Distribusi CBT',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primaryGreen,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.sync, color: Colors.white, size: 20),
            onPressed: () => _loadPackages(showFeedback: true),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 8),
          const UserAvatarBadge(radius: 16),
        ],
      ),
    );
  }

  Widget _buildTopHeroCard(int totalQuestions) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.adaptiveCard(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.adaptiveBorder(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bank Soal Kejuruan',
                        style: AppTextStyles.headline2.copyWith(fontSize: 20),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Materi & Simulasi UKK RPL & TKJ Standar SKKNI',
                        style: AppTextStyles.caption.copyWith(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$totalQuestions',
                      style: AppTextStyles.headline1.copyWith(
                        color: AppColors.primaryBlue,
                        fontSize: 26,
                      ),
                    ),
                    Text(
                      'Butir Soal\nAktif',
                      textAlign: TextAlign.right,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 10,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _showCreatePackageDialog,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.add_circle_outline, size: 16),
                    label: const Text(
                      'Buat Paket Baru',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _showExcelImportInfo,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryBlue,
                      side: const BorderSide(color: AppColors.primaryBlue),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.description_outlined, size: 16),
                    label: const Text(
                      'Impor Soal Excel',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _showManageMaterialsDialog,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryGreen,
                  side: const BorderSide(color: AppColors.primaryGreen),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.menu_book_outlined, size: 16),
                label: const Text(
                  'Kelola Materi Kejuruan (RPL & TKJ)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _buildChip(
            'Semua Modul (${_packages.length})',
            Icons.view_headline,
            _selectedFilter == 0,
            () => setState(() => _selectedFilter = 0),
          ),
          const SizedBox(width: 8),
          _buildChip(
            'RPL (Software)',
            Icons.code,
            _selectedFilter == 1,
            () => setState(() => _selectedFilter = 1),
          ),
          const SizedBox(width: 8),
          _buildChip(
            'TKJ (Jaringan)',
            Icons.dns,
            _selectedFilter == 2,
            () => setState(() => _selectedFilter = 2),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(
    String label,
    IconData icon,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryBlue
              : AppColors.adaptiveCard(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryBlue
                : AppColors.adaptiveBorder(context),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : AppColors.adaptiveTextPrimary(context),
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPackageCard(Map<String, dynamic> pkg) {
    final id = pkg['id']?.toString() ?? '';
    final title = pkg['title'] as String? ?? 'Paket UKK';
    final desc = pkg['description'] as String? ?? '';
    final category = pkg['category'] as String? ?? 'RPL';
    final difficulty = pkg['difficulty'] as String? ?? 'Menengah';
    final count = (pkg['question_count'] as num?)?.toInt() ?? 5;
    final duration = (pkg['duration_minutes'] as num?)?.toInt() ?? 45;
    final isTkj = category.toLowerCase().contains('jaringan');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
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
                _buildTag(
                  isTkj ? 'TKJ' : 'RPL',
                  (isTkj ? AppColors.primaryOrange : AppColors.primaryBlue)
                      .withValues(alpha: 0.1),
                  isTkj ? AppColors.primaryOrange : AppColors.primaryBlue,
                ),
                const SizedBox(width: 6),
                _buildTag(
                  difficulty,
                  AppColors.primaryGreen.withValues(alpha: 0.1),
                  AppColors.primaryGreen,
                ),
                const Spacer(),
                const Icon(
                  Icons.circle,
                  color: AppColors.primaryGreen,
                  size: 8,
                ),
                const SizedBox(width: 4),
                Text(
                  'Aktif',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primaryGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(title, style: AppTextStyles.subtitle1.copyWith(fontSize: 14)),
            const SizedBox(height: 4),
            Text(desc, style: AppTextStyles.caption.copyWith(fontSize: 11)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.adaptiveSurface(context),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildStatItem('Jumlah Soal', '$count Butir'),
                  _buildStatItem('Durasi', '$duration Menit'),
                  _buildStatItem(
                    'KKM Kelulusan',
                    '75.00',
                    valueColor: AppColors.primaryBlue,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LatihanSoalScreen(
                            packageId: id,
                            packageTitle: title,
                            category: category,
                            difficulty: difficulty,
                            durationMinutes: duration,
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.visibility_outlined, size: 15),
                    label: const Text(
                      'Pratinjau Soal',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showScheduleDialog(title),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.adaptiveTextPrimary(context),
                      side: BorderSide(color: AppColors.adaptiveBorder(context)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.send, size: 15),
                    label: const Text(
                      'Jadwalkan CBT',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showAddQuestionDialog(id, title),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryBlue,
                      side: const BorderSide(color: AppColors.primaryBlue),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.add, size: 15),
                    label: const Text(
                      'Tambah Soal',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _showManageQuestionsDialog(id, title),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryGreen,
                    side: const BorderSide(color: AppColors.primaryGreen),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.list_alt_outlined, size: 15),
                  label: const Text(
                    'Kelola Soal',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Hapus Paket',
                  onPressed: () => _confirmDeletePackage(id, title),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.errorRed,
                    size: 20,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddQuestionDialog(String packageId, String packageTitle) async {
    final questionController = TextEditingController();
    final optControllers = List.generate(5, (_) => TextEditingController());
    final explanationController = TextEditingController();
    int correctIndex = 0;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Tambah Soal • $packageTitle'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: questionController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Teks Pertanyaan'),
                ),
                const SizedBox(height: 8),
                for (int i = 0; i < 5; i++) ...[
                  TextField(
                    controller: optControllers[i],
                    decoration: InputDecoration(
                      labelText:
                          'Opsi ${String.fromCharCode(65 + i)}${i < 2 ? ' *' : ' (opsional)'}',
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                DropdownButtonFormField<int>(
                  initialValue: correctIndex,
                  decoration: const InputDecoration(labelText: 'Kunci Jawaban'),
                  items: [
                    for (int i = 0; i < 5; i++)
                      DropdownMenuItem(
                        value: i,
                        child: Text('Opsi ${String.fromCharCode(65 + i)}'),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => correctIndex = v);
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: explanationController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Pembahasan'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final options = optControllers
                    .map((c) => c.text.trim())
                    .where((t) => t.isNotEmpty)
                    .toList();
                if (questionController.text.trim().isEmpty ||
                    options.length < 2 ||
                    correctIndex >= options.length) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Isi pertanyaan, minimal 2 opsi, dan pilih kunci jawaban yang terisi.',
                      ),
                      backgroundColor: AppColors.errorRed,
                    ),
                  );
                  return;
                }
                try {
                  await BackendConfig().addQuestionToPackage(
                    packageId: packageId,
                    questionText: questionController.text,
                    options: options,
                    correctIndex: correctIndex,
                    explanation: explanationController.text,
                  );
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  await _loadPackages(showFeedback: false);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Butir soal berhasil ditambahkan ke Supabase.'),
                      backgroundColor: AppColors.primaryGreen,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal menambah soal: $e'),
                      backgroundColor: AppColors.errorRed,
                    ),
                  );
                }
              },
              child: const Text('Simpan Soal'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showManageQuestionsDialog(
    String packageId,
    String packageTitle,
  ) async {
    var questions = await BackendConfig().fetchPackageQuestions(packageId);
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Kelola Soal • $packageTitle'),
          content: SizedBox(
            width: 340,
            child: questions.isEmpty
                ? const Text('Belum ada butir soal pada paket ini.')
                : SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (int i = 0; i < questions.length; i++)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              '${i + 1}. ${questions[i].questionText}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              'Kunci: Opsi ${String.fromCharCode(65 + questions[i].correctIndex)}',
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 18,
                                color: AppColors.errorRed,
                              ),
                              onPressed: () async {
                                try {
                                  await BackendConfig().deleteQuestion(
                                    questionId: questions[i].id,
                                    packageId: packageId,
                                  );
                                  final updated = await BackendConfig()
                                      .fetchPackageQuestions(packageId);
                                  setDialogState(() => questions = updated);
                                  await _loadPackages(showFeedback: false);
                                } catch (e) {
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Gagal menghapus soal: $e'),
                                      backgroundColor: AppColors.errorRed,
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeletePackage(String packageId, String title) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Paket Soal?'),
        content: Text('Paket "$title" beserta seluruh soalnya akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.errorRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await BackendConfig().deleteExamPackage(packageId);
      await _loadPackages(showFeedback: false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus paket: $e'),
          backgroundColor: AppColors.errorRed,
        ),
      );
    }
  }

  Future<void> _showManageMaterialsDialog() async {
    final titleController = TextEditingController();
    final contentController = TextEditingController();
    final linkController = TextEditingController();
    String selectedCategory = 'Pemrograman Web (RPL)';
    List<Map<String, dynamic>> materials = const [];
    try {
      materials = await BackendConfig().fetchMaterials();
    } catch (_) {}
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Kelola Materi Kejuruan'),
          content: SizedBox(
            width: 340,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Judul Materi'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: selectedCategory,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: const [
                      DropdownMenuItem(
                        value: 'Pemrograman Web (RPL)',
                        child: Text('Pemrograman Web (RPL)'),
                      ),
                      DropdownMenuItem(
                        value: 'Basis Data (RPL)',
                        child: Text('Basis Data (RPL)'),
                      ),
                      DropdownMenuItem(
                        value: 'Jaringan Komputer (TKJ)',
                        child: Text('Jaringan Komputer (TKJ)'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => selectedCategory = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: contentController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Ringkasan Materi',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: linkController,
                    decoration: const InputDecoration(
                      labelText: 'Tautan Video / Path PDF (opsional)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await FilePicker.pickFile(
                          type: FileType.custom,
                          allowedExtensions: ['pdf'],
                        );
                        if (picked == null) return;
                        try {
                          final path = await BackendConfig().uploadMaterialFile(
                            fileName: picked.name,
                            bytes: await picked.readAsBytes(),
                          );
                          setDialogState(() => linkController.text = path);
                        } catch (e) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Gagal mengunggah PDF: $e'),
                              backgroundColor: AppColors.errorRed,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.upload_file, size: 16),
                      label: const Text('Unggah File PDF ke Supabase'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        try {
                          await BackendConfig().createMaterial(
                            title: titleController.text,
                            category: selectedCategory,
                            content: contentController.text,
                            link: linkController.text,
                          );
                          titleController.clear();
                          contentController.clear();
                          linkController.clear();
                          final updated =
                              await BackendConfig().fetchMaterials();
                          setDialogState(() => materials = updated);
                        } catch (e) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Gagal menyimpan materi: $e'),
                              backgroundColor: AppColors.errorRed,
                            ),
                          );
                        }
                      },
                      child: const Text('Terbitkan Materi'),
                    ),
                  ),
                  const Divider(height: 20),
                  Text(
                    'Materi Tersimpan (${materials.length})',
                    style: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (materials.isEmpty)
                    Text('Belum ada materi.', style: AppTextStyles.caption)
                  else
                    for (final m in materials.take(6))
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          m['title']?.toString() ?? '-',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(m['category']?.toString() ?? ''),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: AppColors.errorRed,
                          ),
                          onPressed: () async {
                            final mid = m['id']?.toString() ?? '';
                            if (mid.isEmpty) return;
                            await BackendConfig().deleteMaterial(mid);
                            final updated =
                                await BackendConfig().fetchMaterials();
                            setDialogState(() => materials = updated);
                          },
                        ),
                      ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreatePackageDialog() async {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    String selectedCategory = 'Pemrograman Web';
    String selectedDifficulty = 'Level 2 (Menengah)';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Buat Paket Soal Baru'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Judul Paket'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(labelText: 'Deskripsi'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: const [
                    DropdownMenuItem(
                      value: 'Pemrograman Web',
                      child: Text('Pemrograman Web'),
                    ),
                    DropdownMenuItem(
                      value: 'Basis Data & SQL',
                      child: Text('Basis Data & SQL'),
                    ),
                    DropdownMenuItem(
                      value: 'Jaringan Komputer',
                      child: Text('Jaringan Komputer'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedCategory = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await BackendConfig().createExamPackage(
                    title: titleController.text,
                    description: descController.text,
                    category: selectedCategory,
                    difficulty: selectedDifficulty,
                    durationMinutes: _selectedTimer == 0
                        ? 60
                        : (_selectedTimer == 2 ? 120 : 90),
                  );
                  await _loadPackages();
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Paket soal baru berhasil disimpan.'),
                      backgroundColor: AppColors.primaryGreen,
                    ),
                  );
                } catch (error) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal membuat paket: $error'),
                      backgroundColor: AppColors.errorRed,
                    ),
                  );
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    titleController.dispose();
    descController.dispose();
  }

  void _showExcelImportInfo() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Format Impor Soal CSV/Excel'),
        content: const Text(
          'Kolom wajib untuk impor massal ke tabel questions Supabase:\n'
          '1. package_id (UUID paket)\n'
          '2. question_text\n'
          '3. options (JSON array 4 pilihan)\n'
          '4. correct_index (0-3)\n'
          '5. explanation',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  void _showScheduleDialog(String packageTitle) {
    final minutes = _selectedTimer == 0 ? 60 : (_selectedTimer == 2 ? 120 : 90);
    final targets = [
      if (_targetRpl1) 'XII RPL 1',
      if (_targetRpl2) 'XII RPL 2',
    ].join(' & ');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Jadwal Simulasi CBT'),
        content: Text(
          'Paket: $packageTitle\n'
          'Target Rombel: ${targets.isEmpty ? 'Belum dipilih' : targets}\n'
          'Durasi: $minutes Menit\n'
          'Acak Soal: ${_randomizeQuestions ? 'Ya' : 'Tidak'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('CBT "$packageTitle" dijadwalkan untuk $targets.'),
                  backgroundColor: AppColors.primaryGreen,
                ),
              );
            },
            child: const Text('Konfirmasi'),
          ),
        ],
      ),
    );
  }

  Widget _buildDistribusiLabCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.primaryBlue.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.primaryBlue.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.devices, color: Colors.white, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Distribusi Lab Komputer',
                        style: AppTextStyles.subtitle1.copyWith(fontSize: 14),
                      ),
                      Text(
                        'Atur rombel target & parameter sesi CBT',
                        style: AppTextStyles.caption.copyWith(fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'ROMBEL TARGET UJIAN',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 10,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildCheckbox(
                  'XII RPL 1 (Lab 01)',
                  _targetRpl1,
                  (val) => setState(() => _targetRpl1 = val ?? false),
                ),
                const SizedBox(width: 12),
                _buildCheckbox(
                  'XII RPL 2 (Lab 02)',
                  _targetRpl2,
                  (val) => setState(() => _targetRpl2 = val ?? false),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'BATAS TIMER PENGERJAAN',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 10,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildTimerChip(
                  '60 Menit',
                  _selectedTimer == 0,
                  () => setState(() => _selectedTimer = 0),
                ),
                const SizedBox(width: 8),
                _buildTimerChip(
                  '90 Menit',
                  _selectedTimer == 1,
                  () => setState(() => _selectedTimer = 1),
                ),
                const SizedBox(width: 8),
                _buildTimerChip(
                  '120 Menit',
                  _selectedTimer == 2,
                  () => setState(() => _selectedTimer = 2),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _buildSwitchItem(
              icon: Icons.shuffle,
              title: 'Acak Urutan Butir & Opsi',
              subtitle: 'Cegah kesamaan layar antar meja peserta',
              value: _randomizeQuestions,
              onChanged: (val) => setState(() => _randomizeQuestions = val),
            ),
            const Divider(height: 14),
            _buildSwitchItem(
              icon: Icons.lock_outline,
              title: 'Cache Lokal Offline',
              subtitle: 'Ujian tetap berjalan jika Wi-Fi sekolah putus',
              value: _offlineEncryption,
              onChanged: (val) => setState(() => _offlineEncryption = val),
              isGreen: true,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                _showScheduleDialog(
                  _packages.isNotEmpty
                      ? (_packages.first['title'] as String? ?? 'Paket CBT')
                      : 'Paket CBT',
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                minimumSize: const Size(double.infinity, 44),
                elevation: 0,
              ),
              icon: const Icon(Icons.cloud_upload_outlined, size: 18),
              label: const Text(
                'Kirim Ujian ke Semua Terminal',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRubrikBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(14),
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
                color: AppColors.primaryGreen.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.verified,
                color: AppColors.primaryGreen,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rubrik Penilaian Asesor BNSP',
                    style: AppTextStyles.subtitle2.copyWith(fontSize: 12),
                  ),
                  Text(
                    'Matriks KUK (Kriteria Unjuk Kerja) Standar SKKNI',
                    style: AppTextStyles.caption.copyWith(fontSize: 9),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward,
              color: AppColors.primaryBlue,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTag(String text, Color bg, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.bold,
          fontSize: 9,
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, {Color? valueColor}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption.copyWith(fontSize: 9)),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTextStyles.subtitle2.copyWith(
            fontSize: 11,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildCheckbox(
    String label,
    bool value,
    ValueChanged<bool?> onChanged,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.adaptiveSurface(context),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: value
                ? AppColors.primaryBlue
                : AppColors.adaptiveBorder(context),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: Checkbox(
                value: value,
                onChanged: onChanged,
                activeColor: AppColors.primaryBlue,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimerChip(String label, bool isSelected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primaryBlue
                : AppColors.adaptiveSurface(context),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? AppColors.primaryBlue
                  : AppColors.adaptiveBorder(context),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected
                  ? Colors.white
                  : AppColors.adaptiveTextPrimary(context),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: 11,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSwitchItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool isGreen = false,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: isGreen ? AppColors.primaryGreen : AppColors.primaryBlue,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.subtitle2.copyWith(fontSize: 11)),
              Text(subtitle, style: AppTextStyles.caption.copyWith(fontSize: 9)),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: isGreen
              ? AppColors.primaryGreen
              : AppColors.primaryBlue,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ],
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        border: Border(
          top: BorderSide(color: AppColors.adaptiveBorder(context), width: 1),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: 1,
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.adaptiveCard(context),
        elevation: 0,
        selectedItemColor: AppColors.primaryBlue,
        unselectedItemColor: AppColors.textSecondary,
        selectedLabelStyle: AppTextStyles.caption.copyWith(
          fontWeight: FontWeight.bold,
          fontSize: 10,
        ),
        unselectedLabelStyle: AppTextStyles.caption.copyWith(fontSize: 10),
        onTap: (index) {
          if (index == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const GuruDaftarAsesiScreen()),
            );
          } else if (index == 2) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const GuruDashboardScreen()),
            );
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.class_), label: 'Kelas'),
          BottomNavigationBarItem(
            icon: Icon(Icons.storage),
            label: 'Bank Soal',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.monitor), label: 'Pantauan'),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
