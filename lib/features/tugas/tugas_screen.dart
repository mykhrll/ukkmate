import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/core/widgets/user_avatar_badge.dart';

class TugasScreen extends StatefulWidget {
  const TugasScreen({super.key});

  @override
  State<TugasScreen> createState() => _TugasScreenState();
}

class _TugasScreenState extends State<TugasScreen> {
  late Future<List<Map<String, dynamic>>> _tasksFuture;
  String? _uploadingTaskId;
  int _selectedFilter = 0; // 0: Semua, 1: Dalam Proses, 2: Selesai, 3: Terlewat
  String _sortMode = 'due_date'; // due_date | title | newest
  bool _reminderEnabled = true;

  @override
  void initState() {
    super.initState();
    _tasksFuture = BackendConfig().fetchTasks();
    _loadReminderPref();
  }

  Future<void> _loadReminderPref() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _reminderEnabled = prefs.getBool('ukkmate_task_reminder') ?? true;
    });
  }

  Future<void> _refreshTasks() async {
    setState(() => _tasksFuture = BackendConfig().fetchTasks());
    await _tasksFuture;
  }

  Future<void> _updateStatus(String taskId, String status) async {
    try {
      await BackendConfig().updateTaskStatus(taskId: taskId, status: status);
      await _refreshTasks();
    } catch (error) {
      _showMessage('Gagal memperbarui tugas: $error', isError: true);
    }
  }

  Future<void> _uploadTask(Map<String, dynamic> task) async {
    final taskId = task['id'] as String;
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (file == null) return;

    setState(() => _uploadingTaskId = taskId);
    try {
      final extension = (file.extension ?? '').toLowerCase();
      final contentType = extension == 'pdf'
          ? 'application/pdf'
          : extension == 'png'
          ? 'image/png'
          : 'image/jpeg';
      await BackendConfig().uploadAssignment(
        taskId: taskId,
        fileName: file.name,
        bytes: await file.readAsBytes(),
        contentType: contentType,
      );
      await _refreshTasks();
      _showMessage('Berkas tugas berhasil diunggah.', isError: false);
    } catch (error) {
      _showMessage('Gagal mengunggah berkas: $error', isError: true);
    } finally {
      if (mounted) setState(() => _uploadingTaskId = null);
    }
  }

  void _showMessage(String message, {required bool isError}) {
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
                future: _tasksFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return _buildLoadError(snapshot.error.toString());
                  }
                  final tasks = snapshot.data ?? const [];
                  final activeCount = tasks
                      .where((task) => task['status'] != 'completed')
                      .length;
                  final now = DateTime.now();
                  final filteredTasks = tasks.where((task) {
                    final status = task['status'] as String? ?? 'pending';
                    final dueDate = DateTime.tryParse(
                      task['due_date']?.toString() ?? '',
                    );
                    return switch (_selectedFilter) {
                      1 => status == 'in_progress' || status == 'pending',
                      2 => status == 'completed',
                      3 =>
                        status != 'completed' &&
                            dueDate != null &&
                            dueDate.isBefore(now),
                      _ => true,
                    };
                  }).toList();
                  filteredTasks.sort((a, b) {
                    if (_sortMode == 'title') {
                      return (a['title'] as String? ?? '')
                          .toLowerCase()
                          .compareTo((b['title'] as String? ?? '').toLowerCase());
                    }
                    if (_sortMode == 'newest') {
                      return (b['created_at']?.toString() ?? '')
                          .compareTo(a['created_at']?.toString() ?? '');
                    }
                    return (a['due_date']?.toString() ?? '9999')
                        .compareTo(b['due_date']?.toString() ?? '9999');
                  });
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildActiveTaskCard(activeCount),
                      const SizedBox(height: 24),
                      _buildFilterTabs(),
                      const SizedBox(height: 24),
                      _buildListHeader(filteredTasks.length),
                      const SizedBox(height: 16),
                      if (filteredTasks.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Text(
                              tasks.isEmpty
                                  ? 'Belum ada tugas untuk akun ini.'
                                  : 'Tidak ada tugas pada kategori filter ini.',
                            ),
                          ),
                        )
                      else
                        for (final task in filteredTasks) ...[
                          _buildRemoteTaskCard(task),
                          const SizedBox(height: 16),
                        ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              _buildNotificationTips(),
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
                Text('Tugas / PR', style: AppTextStyles.headline3),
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
                    'Terhubung',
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

  Widget _buildActiveTaskCard(int activeCount) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notification_important,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'TUGAS AKTIF',
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.circle,
                        color: AppColors.errorRed,
                        size: 6,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$activeCount Tugas Belum Selesai',
                    style: AppTextStyles.headline3.copyWith(
                      color: Colors.white,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.access_time,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tenggat terdekat: Besok, 23:59 WIB',
                          style: AppTextStyles.caption.copyWith(
                            color: Colors.white,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    showModalBottomSheet<void>(
                      context: context,
                      backgroundColor: AppColors.adaptiveCard(context),
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(20),
                        ),
                      ),
                      builder: (ctx) => SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kalender Tenggat Tugas UKK',
                                style: AppTextStyles.headline3.copyWith(
                                  color: AppColors.adaptiveTextPrimary(ctx),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Pastikan seluruh tugas praktikum dan unggahan berkas dikirim sebelum pukul 23:59 WIB pada tanggal tenggat masing-masing tugas.',
                                style: AppTextStyles.bodyText2.copyWith(
                                  color: AppColors.adaptiveTextSecondary(ctx),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text('Tutup'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Lihat Kalender',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.primaryBlue,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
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

  Widget _buildFilterTabs() {
    const labels = ['Semua', 'Dalam Proses', 'Selesai', 'Terlewat'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _buildFilterTab(labels[i], _selectedFilter == i, () {
              setState(() => _selectedFilter = i);
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildFilterTab(String title, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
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
        child: Text(
          title,
          style: AppTextStyles.caption.copyWith(
            color: isSelected
                ? Colors.white
                : AppColors.adaptiveTextPrimary(context),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildListHeader(int taskCount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(
              'Daftar Tugas & PR',
              style: AppTextStyles.headline3.copyWith(fontSize: 16),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.errorRed.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$taskCount Total',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.errorRed,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
        InkWell(
          onTap: () {
            setState(() {
              _sortMode = switch (_sortMode) {
                'due_date' => 'title',
                'title' => 'newest',
                _ => 'due_date',
              };
            });
          },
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
                    'title' => 'Judul A-Z',
                    'newest' => 'Terbaru',
                    _ => 'Tenggat Waktu',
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

  Widget _buildLoadError(String message) {
    return Column(
      children: [
        Text('Tugas gagal dimuat: $message'),
        TextButton(onPressed: _refreshTasks, child: const Text('Coba lagi')),
      ],
    );
  }

  Widget _buildRemoteTaskCard(Map<String, dynamic> task) {
    final taskId = task['id'] as String;
    final status = task['status'] as String? ?? 'pending';
    final isCompleted = status == 'completed';
    final isInProgress = status == 'in_progress';
    final dueDate = DateTime.tryParse(task['due_date']?.toString() ?? '');
    final deadline = dueDate == null
        ? 'Tanpa tenggat'
        : 'Tenggat: ${dueDate.day}/${dueDate.month}/${dueDate.year}';
    final isUploading = _uploadingTaskId == taskId;

    return _buildTaskCard(
      task['title'] as String? ?? 'Tugas',
      'UKKMate',
      'Tugas ini tersimpan pada akun Anda.',
      'Tugas',
      'Supabase',
      deadline,
      isCompleted ? AppColors.primaryGreen : AppColors.warningOrange,
      isCompleted ? '100%' : '0%',
      status.replaceAll('_', ' '),
      'Status dari database',
      isUploading
          ? 'Mengunggah...'
          : isCompleted
          ? 'Selesai'
          : isInProgress
          ? task['submission_path'] == null
                ? 'Unggah Jawaban'
                : 'Ganti Jawaban'
          : 'Mulai Kerjakan',
      AppColors.primaryBlue,
      isCompleted: isCompleted,
      onPressed: isCompleted || isUploading
          ? null
          : isInProgress
          ? () => _uploadTask(task)
          : () => _updateStatus(taskId, 'in_progress'),
    );
  }

  Widget _buildTaskCard(
    String title,
    String teacher,
    String desc,
    String badge1,
    String badge2,
    String deadlineBadge,
    Color deadlineColor,
    String progressVal,
    String progressText,
    String sisaText,
    String buttonText,
    Color buttonColor, {
    bool isCompleted = false,
    VoidCallback? onPressed,
  }) {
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
                badge1,
                AppColors.primaryBlue.withValues(alpha: 0.1),
                AppColors.primaryBlue,
              ),
              const SizedBox(width: 8),
              _buildSmallBadge(
                badge2,
                AppColors.warningOrange.withValues(alpha: 0.1),
                AppColors.warningOrange,
              ),
              const Spacer(),
              _buildSmallBadge(
                deadlineBadge,
                deadlineColor.withValues(alpha: 0.1),
                deadlineColor,
                icon: isCompleted
                    ? Icons.check_circle
                    : Icons.warning_amber_rounded,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(title, style: AppTextStyles.headline3.copyWith(fontSize: 16)),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.person,
                color: AppColors.textSecondary,
                size: 14,
              ),
              const SizedBox(width: 4),
              Text(
                'Guru: $teacher',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            desc,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textPrimary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isCompleted
                  ? AppColors.primaryGreen.withValues(alpha: 0.05)
                  : AppColors.backgroundLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isCompleted
                    ? AppColors.primaryGreen.withValues(alpha: 0.2)
                    : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                if (isCompleted)
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryGreen,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      progressVal,
                      style: AppTextStyles.headline3.copyWith(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  )
                else
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 36,
                        height: 36,
                        child: CircularProgressIndicator(
                          value:
                              double.parse(progressVal.replaceAll('%', '')) /
                              100,
                          backgroundColor: AppColors.borderLight,
                          color: AppColors.primaryBlue,
                          strokeWidth: 4,
                        ),
                      ),
                      Text(
                        progressVal,
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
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
                        isCompleted ? 'Nilai Tugas' : 'Progres: $progressText',
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sisaText,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: onPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isCompleted
                        ? AppColors.backgroundLight
                        : buttonColor,
                    foregroundColor: isCompleted
                        ? AppColors.textPrimary
                        : Colors.white,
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
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: isCompleted ? AppColors.textPrimary : Colors.white,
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

  Widget _buildSmallBadge(
    String text,
    Color bgColor,
    Color textColor, {
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: textColor, size: 12),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: AppTextStyles.caption.copyWith(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationTips() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.warningOrange.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_active,
              color: AppColors.warningOrange,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Notifikasi Pengingat',
                  style: AppTextStyles.bodyText.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Aktifkan notifikasi agar tidak terlewat tenggat waktu tugas harianmu.',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _reminderEnabled,
            onChanged: (val) async {
              setState(() => _reminderEnabled = val);
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('ukkmate_task_reminder', val);
              _showMessage(
                val
                    ? 'Pengingat tenggat tugas diaktifkan.'
                    : 'Pengingat tenggat tugas dinonaktifkan.',
                isError: false,
              );
            },
            activeThumbColor: AppColors.primaryBlue,
          ),
        ],
      ),
    );
  }
}
