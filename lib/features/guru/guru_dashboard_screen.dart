import 'package:flutter/material.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/core/utils/date_formatter.dart';
import 'package:ukkmate/features/chatbot/chatbot_screen.dart';
import 'package:ukkmate/features/guru/guru_bank_soal_screen.dart';
import 'package:ukkmate/features/guru/guru_daftar_asesi_screen.dart';
import 'package:ukkmate/features/guru/guru_presensi_scan_screen.dart';

class GuruDashboardScreen extends StatefulWidget {
  final bool embedded;
  const GuruDashboardScreen({super.key, this.embedded = false});

  @override
  State<GuruDashboardScreen> createState() => _GuruDashboardScreenState();
}

class _GuruDashboardScreenState extends State<GuruDashboardScreen> {
  Map<String, dynamic>? _teacherProfile;
  List<Map<String, dynamic>> _classes = const [];
  List<Map<String, dynamic>> _students = const [];
  List<Map<String, dynamic>> _examResults = const [];
  List<Map<String, dynamic>> _examSessions = const [];
  String _selectedClass = 'Semua Kelas';
  bool _isLoading = true;
  String _lastSyncTime = DateFormatter.getCurrentTimeWib();

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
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
        _examSessions = List<Map<String, dynamic>>.from(
          data['examSessions'] as List,
        );
        _lastSyncTime = DateFormatter.getCurrentTimeWib();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  String _studentClassLabel(Map<String, dynamic> student) {
    final className = (student['class_name'] as String? ?? '').trim();
    if (className.isNotEmpty) return className;
    final major = (student['major'] as String? ?? '').trim().toUpperCase();
    if (major.isNotEmpty) return 'XII $major 1';
    return 'Belum ada kelas';
  }

  List<Map<String, dynamic>> get _filteredStudents {
    if (_selectedClass == 'Semua Kelas') return _students;
    return _students
        .where((s) => _studentClassLabel(s) == _selectedClass)
        .toList();
  }

  Map<String, List<Map<String, dynamic>>> get _resultsByStudentId {
    final map = <String, List<Map<String, dynamic>>>{};
    for (final r in _examResults) {
      final uid = r['user_id']?.toString() ?? '';
      if (uid.isNotEmpty) map.putIfAbsent(uid, () => []).add(r);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final students = _filteredStudents;
    final byStudent = _resultsByStudentId;

    int readyCount = 0;
    int remedialCount = 0;
    final allScores = <int>[];
    for (final s in students) {
      final uid = s['id']?.toString() ?? '';
      final results = byStudent[uid] ?? const [];
      if (results.isEmpty) continue;
      final latestScore = (results.first['score'] as num?)?.toInt() ?? 0;
      allScores.add(latestScore);
      if (latestScore >= 75) {
        readyCount++;
      } else {
        remedialCount++;
      }
    }

    final avgScore = allScores.isEmpty
        ? 0.0
        : allScores.reduce((a, b) => a + b) / allScores.length;
    final readyPct = students.isEmpty
        ? '0%'
        : '${((readyCount / students.length) * 100).toStringAsFixed(1)}%';

    return Scaffold(
      backgroundColor: AppColors.adaptiveBg(context),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadDashboard,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                _buildTeacherInfo(),
                _buildFilterSection(),
                _buildProgressSection(
                  totalStudents: students.length,
                  readyCount: readyCount,
                  readyPct: readyPct,
                  remedialCount: remedialCount,
                  avgScore: avgScore,
                ),
                _buildQuickActions(students, allScores, avgScore),
                _buildLiveMonitor(students, byStudent),
                _buildSchoolBanner(),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: widget.embedded ? null : _buildBottomNav(context),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final nipOrEmail = (_teacherProfile?['email'] as String?) ?? 'Guru Penguji';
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
                Text(
                  nipOrEmail,
                  style: AppTextStyles.caption.copyWith(
                    color: Colors.white60,
                    fontSize: 9,
                    fontFamily: 'monospace',
                  ),
                  overflow: TextOverflow.ellipsis,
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

  Widget _buildTeacherInfo() {
    final teacherName =
        (_teacherProfile?['nama'] as String?)?.trim().isNotEmpty == true
        ? _teacherProfile!['nama'] as String
        : 'Guru Pendamping UKK';
    final email = (_teacherProfile?['email'] as String?) ?? 'Portal Sekolah';
    final avatarUrl = _teacherProfile?['avatar_url'] as String?;
    final ImageProvider<Object> avatar = avatarUrl != null
        ? NetworkImage(avatarUrl)
        : AssetImage(
            BackendConfig.defaultAvatarAsset(
              _teacherProfile?['jenis_kelamin'] as String?,
            ),
          );

    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: Row(
        children: [
          CircleAvatar(radius: 24, backgroundImage: avatar),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        teacherName,
                        style: AppTextStyles.subtitle1.copyWith(fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Aktif',
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 8,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: AppTextStyles.caption.copyWith(
                    fontFamily: 'monospace',
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.verified,
                      color: AppColors.primaryGreen,
                      size: 12,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Guru Pendamping UKK RPL & TKJ',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.primaryGreen,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterSection() {
    final classOptions = <String>[
      'Semua Kelas',
      ...{
        ..._classes.map((c) => c['name']?.toString() ?? '').where((n) => n.isNotEmpty),
        ..._students.map(_studentClassLabel),
      },
    ];
    if (!classOptions.contains(_selectedClass)) {
      classOptions.add(_selectedClass);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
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
                const Icon(
                  Icons.filter_list,
                  color: AppColors.textSecondary,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  'Filter Kelompok Siswa',
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  'Tersinkron $_lastSyncTime',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primaryGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppColors.adaptiveSurface(context),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.adaptiveBorder(context),
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedClass,
                        isExpanded: true,
                        dropdownColor: AppColors.adaptiveCard(context),
                        style: AppTextStyles.subtitle2.copyWith(
                          fontSize: 12,
                          color: AppColors.adaptiveTextPrimary(context),
                        ),
                        items: classOptions
                            .map(
                              (name) => DropdownMenuItem(
                                value: name,
                                child: Text(name),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedClass = val);
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.adaptiveSurface(context),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.adaptiveBorder(context),
                      ),
                    ),
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tahun Ajaran',
                              style: AppTextStyles.caption.copyWith(fontSize: 9),
                            ),
                            Text(
                              DateFormatter.currentAcademicYear,
                              style: AppTextStyles.subtitle2.copyWith(
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.calendar_today,
                          color: AppColors.textSecondary,
                          size: 14,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressSection({
    required int totalStudents,
    required int readyCount,
    required String readyPct,
    required int remedialCount,
    required double avgScore,
  }) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Progres Kelayakan UKK',
                style: AppTextStyles.subtitle1.copyWith(fontSize: 15),
              ),
              TextButton(
                onPressed: _loadDashboard,
                child: const Text('Muat Ulang'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Total Binaan',
                  '$totalStudents',
                  'Siswa',
                  '$_selectedClass aktif',
                  AppColors.primaryBlue,
                  Icons.people,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildStatCard(
                  'Siap UKK',
                  '$readyCount',
                  null,
                  'Memenuhi KKM (>=75)',
                  AppColors.primaryGreen,
                  Icons.check_circle,
                  percentage: readyPct,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.warningOrange.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.warningOrange.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Remidial',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.warningOrange,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.warningOrange,
                            size: 18,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      RichText(
                        text: TextSpan(
                          text: '$remedialCount ',
                          style: AppTextStyles.headline2.copyWith(
                            fontSize: 28,
                            color: AppColors.warningOrange,
                          ),
                          children: [
                            TextSpan(
                              text: 'Siswa',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.warningOrange,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'Skor di bawah KKM',
                        style: AppTextStyles.caption.copyWith(fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.adaptiveCard(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.adaptiveBorder(context),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Rerata CBT',
                            style: AppTextStyles.caption.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Icon(
                            Icons.bar_chart,
                            color: AppColors.primaryBlue,
                            size: 18,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      RichText(
                        text: TextSpan(
                          text: avgScore.toStringAsFixed(1),
                          style: AppTextStyles.headline2.copyWith(fontSize: 28),
                          children: [
                            TextSpan(text: '/100', style: AppTextStyles.caption),
                          ],
                        ),
                      ),
                      Text(
                        '${_examSessions.length} sesi tercatat',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primaryGreen,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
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

  Widget _buildStatCard(
    String title,
    String value,
    String? unit,
    String subtitle,
    Color color,
    IconData icon, {
    String? percentage,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Icon(icon, color: color, size: 18),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(value, style: AppTextStyles.headline2.copyWith(fontSize: 28)),
              if (unit != null) ...[
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(unit, style: AppTextStyles.caption),
                ),
              ],
              if (percentage != null) ...[
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      percentage,
                      style: AppTextStyles.caption.copyWith(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: AppTextStyles.caption.copyWith(fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildQuickActions(
    List<Map<String, dynamic>> students,
    List<int> scores,
    double avgScore,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Aksi Cepat Guru',
            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const GuruBankSoalScreen(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.send, size: 16),
                  label: const Text(
                    'Kelola Bank Soal',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Rekap Nilai Kelas'),
                        content: Text(
                          'Kelas: $_selectedClass\n'
                          'Jumlah Siswa Terdaftar: ${students.length}\n'
                          'Siswa Sudah Ujian: ${scores.length}\n'
                          'Rerata Skor CBT: ${avgScore.toStringAsFixed(1)} / 100',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Tutup'),
                          ),
                        ],
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.adaptiveTextPrimary(context),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    side: BorderSide(color: AppColors.adaptiveBorder(context)),
                  ),
                  icon: const Icon(Icons.bar_chart, size: 16),
                  label: const Text(
                    'Rekap Nilai',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const GuruPresensiScanScreen(),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              icon: const Icon(Icons.qr_code_scanner, size: 17),
              label: const Text(
                'Scan Presensi QR Asesi',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _showAttendanceHistorySheet(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.adaptiveTextPrimary(context),
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                side: BorderSide(color: AppColors.adaptiveBorder(context)),
              ),
              icon: const Icon(Icons.fact_check_outlined, size: 17),
              label: const Text(
                'Lihat & Hapus Riwayat Presensi QR',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAttendanceHistorySheet(BuildContext context) async {
    List<Map<String, dynamic>> records = await BackendConfig()
        .fetchExamAttendance();
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.adaptiveCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.55,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Riwayat Presensi QR (${records.length})',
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
                  Expanded(
                    child: records.isEmpty
                        ? Center(
                            child: Text(
                              'Belum ada data presensi QR yang tercatat.',
                              style: AppTextStyles.bodyText2.copyWith(
                                color: AppColors.adaptiveTextSecondary(ctx),
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: records.length,
                            separatorBuilder: (_, _) => Divider(
                              color: AppColors.adaptiveBorder(ctx),
                              height: 12,
                            ),
                            itemBuilder: (_, index) {
                              final item = records[index];
                              final synced = item['synced'] == true;
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                  synced
                                      ? Icons.cloud_done_outlined
                                      : Icons.schedule,
                                  color: synced
                                      ? AppColors.primaryGreen
                                      : AppColors.warningOrange,
                                ),
                                title: Text(
                                  item['student_name']?.toString() ?? 'Peserta',
                                  style: AppTextStyles.bodyText2.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.adaptiveTextPrimary(ctx),
                                  ),
                                ),
                                subtitle: Text(
                                  item['package_title']?.toString() ?? 'CBT',
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.adaptiveTextSecondary(ctx),
                                  ),
                                ),
                                trailing: IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: AppColors.errorRed,
                                  ),
                                  tooltip: 'Hapus presensi',
                                  onPressed: () async {
                                    await BackendConfig().deleteExamAttendance(
                                      id: item['id']?.toString(),
                                      sessionId: item['session_id']?.toString(),
                                      studentUid:
                                          item['student_uid']?.toString(),
                                    );
                                    final updated = await BackendConfig()
                                        .fetchExamAttendance();
                                    setSheetState(() => records = updated);
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLiveMonitor(
    List<Map<String, dynamic>> students,
    Map<String, List<Map<String, dynamic>>> byStudent,
  ) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Pantauan Asesi & Hasil CBT',
                style: AppTextStyles.subtitle1.copyWith(fontSize: 15),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.errorRed.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.circle, color: AppColors.errorRed, size: 6),
                    const SizedBox(width: 4),
                    Text(
                      'Supabase Live',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.errorRed,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else if (students.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Text(
                'Belum ada akun siswa terdaftar atau peran akun ini belum ditetapkan sebagai guru/admin di Supabase.',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            )
          else
            for (final student in students) ...[
              _buildStudentMonitorCard(
                student,
                byStudent[student['id']?.toString() ?? ''] ?? const [],
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildStudentMonitorCard(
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
        ? 'BELUM UJIAN'
        : passed
        ? 'KOMPETEN'
        : 'PERLU REMEDIAL';
    final statusColor = latest == null
        ? AppColors.textSecondary
        : passed
        ? AppColors.primaryGreen
        : AppColors.warningOrange;
    final detail = latest == null
        ? 'Belum ada riwayat pengerjaan CBT'
        : 'Terakhir: ${latest['package_title'] ?? 'Simulasi UKK'}';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundImage: (student['avatar_url'] as String?) != null &&
                        (student['avatar_url'] as String).isNotEmpty
                    ? NetworkImage(student['avatar_url'] as String)
                    : AssetImage(
                        BackendConfig.defaultAvatarAsset(
                          student['jenis_kelamin'] as String?,
                        ),
                      ) as ImageProvider<Object>,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppTextStyles.subtitle2.copyWith(fontSize: 13),
                    ),
                    Text(
                      'NISN. $nisn  •  $kelas',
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
                  Text(
                    score == '-' ? '-' : '$score /100',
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
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                passed ? Icons.check_circle_outline : Icons.info_outline,
                color: statusColor,
                size: 14,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  detail,
                  style: AppTextStyles.caption.copyWith(fontSize: 10),
                ),
              ),
              TextButton(
                onPressed: () => _showAssignTaskDialog(student),
                child: const Text(
                  'Beri Tugas Lab',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showAssignTaskDialog(Map<String, dynamic> student) async {
    final controller = TextEditingController(
      text: 'Remedial & Latihan Soal UKK',
    );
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
                    content: Text('Tugas berhasil dikirim ke akun siswa.'),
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

  Widget _buildSchoolBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.primaryGreen.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.primaryGreen.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.school, color: AppColors.primaryGreen),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Portal Asesor UKKMate',
                    style: AppTextStyles.subtitle2.copyWith(fontSize: 13),
                  ),
                  Text(
                    'Data asesi & capaian CBT disinkronkan melalui Supabase RLS khusus guru.',
                    style: AppTextStyles.caption.copyWith(fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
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
        currentIndex: 2,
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
          } else if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const GuruBankSoalScreen()),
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
