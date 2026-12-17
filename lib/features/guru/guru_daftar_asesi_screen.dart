import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/core/utils/date_formatter.dart';
import 'package:ukkmate/features/chatbot/chatbot_screen.dart';
import 'package:ukkmate/features/guru/guru_bank_soal_screen.dart';
import 'package:ukkmate/features/guru/guru_dashboard_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class GuruDaftarAsesiScreen extends StatefulWidget {
  final bool embedded;
  const GuruDaftarAsesiScreen({super.key, this.embedded = false});

  @override
  State<GuruDaftarAsesiScreen> createState() => _GuruDaftarAsesiScreenState();
}

class _GuruDaftarAsesiScreenState extends State<GuruDaftarAsesiScreen> {
  final TextEditingController _searchController = TextEditingController();
  Map<String, dynamic>? _teacherProfile;
  List<Map<String, dynamic>> _classes = const [];
  List<Map<String, dynamic>> _students = const [];
  List<Map<String, dynamic>> _examResults = const [];
  String _selectedRombel = 'Semua';
  int _selectedStatusFilter = 0; // 0: Semua, 1: Siap UKK, 2: Perlu Remedial
  bool _sortByScoreDesc = true;
  bool _isLoading = true;
  String _lastSync = DateFormatter.getCurrentTimeWib();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData({bool showFeedback = false}) async {
    setState(() => _isLoading = true);
    try {
      final data = await BackendConfig().fetchGuruOverview();
      if (!mounted) return;
      setState(() {
        _teacherProfile = data['teacherProfile'] as Map<String, dynamic>?;
        _classes = List<Map<String, dynamic>>.from(data['classes'] as List);
        _students = List<Map<String, dynamic>>.from(data['students'] as List);
        _examResults = List<Map<String, dynamic>>.from(
          data['examResults'] as List,
        );
        _lastSync = DateFormatter.getCurrentTimeWib();
        _isLoading = false;
      });
      if (showFeedback) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Daftar asesi disinkronkan (${_students.length} siswa ditemukan).',
            ),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (showFeedback) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyinkronkan data: $error'),
            backgroundColor: AppColors.errorRed,
          ),
        );
      }
    }
  }

  Map<String, List<Map<String, dynamic>>> get _resultsByStudentId {
    final map = <String, List<Map<String, dynamic>>>{};
    for (final r in _examResults) {
      final uid = r['user_id']?.toString() ?? '';
      if (uid.isNotEmpty) map.putIfAbsent(uid, () => []).add(r);
    }
    return map;
  }

  String _studentClassLabel(Map<String, dynamic> student) {
    final className = (student['class_name'] as String? ?? '').trim();
    if (className.isNotEmpty) return className;
    final major = (student['major'] as String? ?? '').trim().toUpperCase();
    if (major.isNotEmpty) return 'XII $major 1';
    return 'Belum ada kelas';
  }

  int _latestScoreFor(String studentId, Map<String, List<Map<String, dynamic>>> byStudent) {
    final list = byStudent[studentId];
    if (list == null || list.isEmpty) return -1;
    return (list.first['score'] as num?)?.toInt() ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final byStudent = _resultsByStudentId;
    final rombelFiltered = _selectedRombel == 'Semua'
        ? _students
        : _students
              .where(
                (s) => _studentClassLabel(s) == _selectedRombel,
              )
              .toList();

    final readyCount = rombelFiltered
        .where((s) => _latestScoreFor(s['id'].toString(), byStudent) >= 75)
        .length;
    final remedialCount = rombelFiltered
        .where((s) {
          final score = _latestScoreFor(s['id'].toString(), byStudent);
          return score >= 0 && score < 75;
        })
        .length;

    final query = _searchController.text.trim().toLowerCase();
    final filtered = rombelFiltered.where((s) {
      final uid = s['id'].toString();
      final score = _latestScoreFor(uid, byStudent);
      final matchesStatus = switch (_selectedStatusFilter) {
        1 => score >= 75,
        2 => score >= 0 && score < 75,
        _ => true,
      };
      final name = (s['nama'] as String? ?? '').toLowerCase();
      final nisn = (s['nisn'] as String? ?? '').toLowerCase();
      final email = (s['email'] as String? ?? '').toLowerCase();
      final matchesQuery =
          query.isEmpty ||
          name.contains(query) ||
          nisn.contains(query) ||
          email.contains(query);
      return matchesStatus && matchesQuery;
    }).toList();

    filtered.sort((a, b) {
      if (_sortByScoreDesc) {
        return _latestScoreFor(
          b['id'].toString(),
          byStudent,
        ).compareTo(_latestScoreFor(a['id'].toString(), byStudent));
      }
      return (a['nama'] as String? ?? '').compareTo(
        b['nama'] as String? ?? '',
      );
    });

    return Scaffold(
      backgroundColor: AppColors.adaptiveBg(context),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _loadData(showFeedback: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                _buildSyncBanner(),
                _buildTeacherInfo(rombelFiltered.length),
                _buildRombelChips(),
                _buildSummaryStats(
                  total: rombelFiltered.length,
                  readyCount: readyCount,
                  remedialCount: remedialCount,
                ),
                _buildSearchBar(),
                _buildFilterTabs(
                  total: rombelFiltered.length,
                  readyCount: readyCount,
                  remedialCount: remedialCount,
                ),
                _buildListHeader(filtered.length),
                const SizedBox(height: 12),
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Text(
                        _students.isEmpty
                            ? 'Belum ada data siswa dari Supabase atau akun belum memiliki role guru/admin.'
                            : 'Tidak ada siswa yang sesuai dengan filter saat ini.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.caption,
                      ),
                    ),
                  )
                else
                  for (final student in filtered) ...[
                    _buildStudentCard(
                      student,
                      byStudent[student['id'].toString()] ?? const [],
                    ),
                    const SizedBox(height: 10),
                  ],
                const SizedBox(height: 20),
                _buildDownloadButton(filtered, byStudent),
                _buildSyncButton(),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: widget.embedded ? null : _buildBottomNav(context),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final avatarUrl = _teacherProfile?['avatar_url'] as String?;
    final ImageProvider<Object> avatar = avatarUrl != null
        ? NetworkImage(avatarUrl)
        : AssetImage(
            BackendConfig.defaultAvatarAsset(
              _teacherProfile?['jenis_kelamin'] as String?,
            ),
          );

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 20, 12),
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
              width: 28,
              height: 28,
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
                Row(
                  children: [
                    Text(
                      'Manajemen Kelas',
                      style: AppTextStyles.caption.copyWith(
                        color: Colors.white60,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.circle,
                      color: AppColors.primaryGreen,
                      size: 6,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Supabase Terhubung',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.primaryGreen,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChatBotScreen()),
              );
            },
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.chat_bubble_outline,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
          CircleAvatar(radius: 16, backgroundImage: avatar),
        ],
      ),
    );
  }

  Widget _buildSyncBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryGreen.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primaryGreen.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryGreen.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.sync,
              color: AppColors.primaryGreen,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sinkronisasi Kelas & Asesi Aktif',
                  style: AppTextStyles.subtitle2.copyWith(fontSize: 12),
                ),
                Text(
                  'Terakhir diperbarui: $_lastSync',
                  style: AppTextStyles.caption.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryGreen,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Aktif',
              style: AppTextStyles.caption.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeacherInfo(int totalStudents) {
    final name =
        (_teacherProfile?['nama'] as String?)?.trim().isNotEmpty == true
        ? _teacherProfile!['nama'] as String
        : 'Guru Penguji & Pembimbing';
    final email = (_teacherProfile?['email'] as String?) ?? 'Akun Guru';

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              'Guru Penguji & Pembimbing',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primaryGreen,
                fontWeight: FontWeight.bold,
                fontSize: 10,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(name, style: AppTextStyles.headline3.copyWith(fontSize: 18)),
          Text(
            email,
            style: AppTextStyles.caption.copyWith(
              fontFamily: 'monospace',
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'ROMBEL AKTIF UKK ${DateFormatter.currentYear}',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                'Total: $totalStudents Siswa',
                style: AppTextStyles.caption.copyWith(fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRombelChips() {
    final rombels = <String>[
      'Semua',
      ...{
        ..._classes.map((c) => c['name']?.toString() ?? '').where((n) => n.isNotEmpty),
        ..._students.map(_studentClassLabel),
      },
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (int i = 0; i < rombels.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              _buildRombelChip(
                rombels[i],
                _selectedRombel == rombels[i],
                () => setState(() => _selectedRombel = rombels[i]),
              ),
            ],
            const SizedBox(width: 8),
            ActionChip(
              avatar: const Icon(
                Icons.add,
                size: 16,
                color: AppColors.primaryBlue,
              ),
              label: const Text(
                'Kelas Baru',
                style: TextStyle(
                  color: AppColors.primaryBlue,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              backgroundColor: AppColors.infoBlueBg,
              side: BorderSide.none,
              onPressed: _showCreateClassDialog,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRombelChip(String label, bool isSelected, VoidCallback onTap) {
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
              Icons.class_,
              color: isSelected ? Colors.white : AppColors.primaryBlue,
              size: 14,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: isSelected
                    ? Colors.white
                    : AppColors.adaptiveTextPrimary(context),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryStats({
    required int total,
    required int readyCount,
    required int remedialCount,
  }) {
    final readyPct = total == 0 ? 0 : ((readyCount / total) * 100).round();
    final remPct = total == 0 ? 0 : ((remedialCount / total) * 100).round();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: _buildMiniStatBox(
              Icons.check_circle,
              AppColors.primaryGreen,
              '$readyPct%',
              '$readyCount',
              'Siap UKK',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildMiniStatBox(
              Icons.warning_amber_rounded,
              AppColors.warningOrange,
              '$remPct%',
              '$remedialCount',
              'Perlu Remedial',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildMiniStatBox(
              Icons.people,
              AppColors.primaryBlue,
              '$total',
              '$total',
              'Total Asesi',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStatBox(
    IconData icon,
    Color color,
    String topRight,
    String value,
    String label,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const Spacer(),
              Text(
                topRight,
                style: AppTextStyles.caption.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(value, style: AppTextStyles.headline3.copyWith(fontSize: 22)),
          Text(label, style: AppTextStyles.caption.copyWith(fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: AppColors.adaptiveCard(context),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.adaptiveBorder(context)),
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            icon: Icon(Icons.search, color: AppColors.textSecondary, size: 20),
            hintText: 'Cari siswa, NISN, atau email...',
            hintStyle: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            border: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterTabs({
    required int total,
    required int readyCount,
    required int remedialCount,
  }) {
    final labels = [
      'Semua ($total)',
      'Siap UKK ($readyCount)',
      'Perlu Remedial ($remedialCount)',
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (int i = 0; i < labels.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              GestureDetector(
                onTap: () => setState(() => _selectedStatusFilter = i),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _selectedStatusFilter == i
                        ? AppColors.primaryBlue
                        : AppColors.adaptiveCard(context),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _selectedStatusFilter == i
                          ? AppColors.primaryBlue
                          : AppColors.adaptiveBorder(context),
                    ),
                  ),
                  child: Text(
                    labels[i],
                    style: AppTextStyles.caption.copyWith(
                      color: _selectedStatusFilter == i
                          ? Colors.white
                          : AppColors.adaptiveTextPrimary(context),
                      fontWeight: _selectedStatusFilter == i
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildListHeader(int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Text(
            'Daftar Asesi Binaan',
            style: AppTextStyles.subtitle1.copyWith(fontSize: 14),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$count Siswa',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primaryBlue,
                fontWeight: FontWeight.bold,
                fontSize: 10,
              ),
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => setState(() => _sortByScoreDesc = !_sortByScoreDesc),
            child: Row(
              children: [
                Text(
                  _sortByScoreDesc ? 'Nilai Tertinggi' : 'Nama A-Z',
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
                const Icon(
                  Icons.swap_vert,
                  color: AppColors.primaryBlue,
                  size: 16,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentCard(
    Map<String, dynamic> student,
    List<Map<String, dynamic>> results,
  ) {
    final name = (student['nama'] as String?)?.trim().isNotEmpty == true
        ? student['nama'] as String
        : (student['email'] as String? ?? 'Siswa');
    final nisn = (student['nisn'] as String?) ?? '-';
    final kelas = _studentClassLabel(student);
    final latest = results.isNotEmpty ? results.first : null;
    final score = latest == null
        ? '-'
        : '${(latest['score'] as num?)?.toInt() ?? 0}';
    final passed = latest != null && ((latest['score'] as num?)?.toInt() ?? 0) >= 75;
    final status = latest == null
        ? 'Belum Ujian'
        : passed
        ? 'Siap UKK'
        : 'Pantauan Khusus';
    final statusColor = latest == null
        ? AppColors.textSecondary
        : passed
        ? AppColors.primaryGreen
        : AppColors.warningOrange;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundImage: AssetImage(
                  BackendConfig.defaultAvatarAsset(
                    student['jenis_kelamin'] as String?,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppTextStyles.subtitle1.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'NISN: $nisn',
                      style: AppTextStyles.caption.copyWith(
                        fontFamily: 'monospace',
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      kelas,
                      style: AppTextStyles.caption.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    score == '-' ? '-' : '$score/100',
                    style: AppTextStyles.headline3.copyWith(fontSize: 18),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      status,
                      style: AppTextStyles.caption.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showAssignTaskDialog(student),
                  icon: const Icon(Icons.assignment_add, size: 15),
                  label: const Text('Beri Tugas', style: TextStyle(fontSize: 11)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _showStudentProgressDialog(student, name, results),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'Detail Progres >',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showAssignTaskDialog(Map<String, dynamic> student) async {
    final controller = TextEditingController(text: 'Latihan Pendalaman UKK');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Kirim Tugas ke ${student['nama'] ?? 'Siswa'}'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Judul Tugas'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await BackendConfig().assignTaskToStudent(
                  studentId: student['id'].toString(),
                  title: controller.text,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Tugas berhasil dikirim.'),
                    backgroundColor: AppColors.primaryGreen,
                  ),
                );
              } catch (error) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Gagal mengirim tugas: $error'),
                    backgroundColor: AppColors.errorRed,
                  ),
                );
              }
            },
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  Future<void> _showCreateClassDialog() async {
    final nameController = TextEditingController();
    String selectedMajor = 'TKJ';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Buat Kelas Baru'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Kelas',
                  hintText: 'Contoh: XII TKJ 1',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: selectedMajor,
                decoration: const InputDecoration(labelText: 'Jurusan'),
                items: const [
                  DropdownMenuItem(value: 'RPL', child: Text('RPL')),
                  DropdownMenuItem(value: 'TKJ', child: Text('TKJ')),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedMajor = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await BackendConfig().createClass(
                    name: nameController.text,
                    major: selectedMajor,
                  );
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  await _loadData(showFeedback: false);
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal membuat kelas: $e'),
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
    nameController.dispose();
  }

  Future<void> _showAssignClassDialog(Map<String, dynamic> student) async {
    final currentClass = _studentClassLabel(student);
    final classController = TextEditingController(
      text: currentClass == 'Belum ada kelas' ? '' : currentClass,
    );
    String selectedMajor =
        (student['major'] as String?)?.toUpperCase() == 'TKJ' ? 'TKJ' : 'RPL';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Atur Kelas • ${student['nama'] ?? 'Siswa'}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: classController,
                decoration: const InputDecoration(
                  labelText: 'Nama Kelas',
                  hintText: 'Contoh: XII TKJ 1',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: selectedMajor,
                decoration: const InputDecoration(labelText: 'Jurusan'),
                items: const [
                  DropdownMenuItem(value: 'RPL', child: Text('RPL')),
                  DropdownMenuItem(value: 'TKJ', child: Text('TKJ')),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedMajor = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  final targetName = classController.text.trim();
                  String? matchingClassId;
                  for (final c in _classes) {
                    if ((c['name'] as String?)?.toLowerCase() ==
                        targetName.toLowerCase()) {
                      matchingClassId = c['id']?.toString();
                      break;
                    }
                  }
                  await BackendConfig().assignStudentToClass(
                    studentId: student['id'].toString(),
                    classId: matchingClassId,
                    className: targetName,
                    major: selectedMajor,
                  );
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  await _loadData(showFeedback: false);
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal memperbarui kelas: $e'),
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
    classController.dispose();
  }

  Future<void> _showStudentProgressDialog(
    Map<String, dynamic> student,
    String name,
    List<Map<String, dynamic>> results,
  ) async {
    final tasks = await BackendConfig().fetchStudentTasksForGuru(
      student['id'].toString(),
    );
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Detail Progres — $name'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Riwayat CBT',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              if (results.isEmpty)
                const Text('Belum ada hasil ujian tersimpan.')
              else
                for (final r in results.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• ${r['package_title'] ?? 'Simulasi'}: ${r['score'] ?? 0}/100',
                      style: AppTextStyles.caption,
                    ),
                  ),
              const Divider(height: 16),
              Text(
                'Tugas & Berkas Dikumpulkan (${tasks.length})',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              if (tasks.isEmpty)
                Text('Belum ada tugas.', style: AppTextStyles.caption)
              else
                for (final t in tasks.take(5)) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '• ${t['title'] ?? '-'} (${t['status'] ?? 'pending'})',
                          style: AppTextStyles.caption,
                        ),
                      ),
                      if ((t['submission_path'] as String?)?.isNotEmpty == true)
                        TextButton(
                          onPressed: () async {
                            try {
                              final url = await BackendConfig()
                                  .createStorageDownloadUrl(
                                    bucket: 'assignments',
                                    path: t['submission_path'] as String,
                                  );
                              await launchUrl(
                                Uri.parse(url),
                                mode: LaunchMode.externalApplication,
                              );
                            } catch (_) {}
                          },
                          child: const Text(
                            'Unduh',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                    ],
                  ),
                ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _showAssignClassDialog(student);
            },
            child: const Text('Atur Kelas'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadButton(
    List<Map<String, dynamic>> students,
    Map<String, List<Map<String, dynamic>>> byStudent,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () {
            final lines = [
              'Nama,NISN,Kelas,Skor Terakhir',
              for (final s in students)
                '${s['nama'] ?? '-'},${s['nisn'] ?? '-'},${_studentClassLabel(s)},${_latestScoreFor(s['id'].toString(), byStudent) < 0 ? '-' : _latestScoreFor(s['id'].toString(), byStudent)}',
            ].join('\n');
            showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Rekap Kesiapan (CSV)'),
                content: SingleChildScrollView(child: SelectableText(lines)),
                actions: [
                  TextButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: lines));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Rekap CSV disalin ke clipboard.'),
                          backgroundColor: AppColors.primaryGreen,
                        ),
                      );
                    },
                    child: const Text('Salin CSV'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(Icons.download, size: 18),
          label: const Text(
            'Ekspor Rekap Kesiapan (CSV)',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
      ),
    );
  }

  Widget _buildSyncButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () => _loadData(showFeedback: true),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.adaptiveTextPrimary(context),
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            side: BorderSide(color: AppColors.adaptiveBorder(context)),
          ),
          icon: const Icon(Icons.sync, size: 16),
          label: const Text(
            'Sinkronkan Daftar Siswa dari Supabase',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ),
      ),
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
        currentIndex: 0,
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
          if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const GuruBankSoalScreen()),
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
