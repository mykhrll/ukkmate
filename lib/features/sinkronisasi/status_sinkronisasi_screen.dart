import 'package:flutter/material.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/services/offline_sync_service.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';

class StatusSinkronisasiScreen extends StatefulWidget {
  const StatusSinkronisasiScreen({super.key});

  @override
  State<StatusSinkronisasiScreen> createState() =>
      _StatusSinkronisasiScreenState();
}

class _StatusSinkronisasiScreenState extends State<StatusSinkronisasiScreen> {
  OfflineStats? _stats;
  List<Map<String, dynamic>> _queue = const [];
  bool _isLoading = true;
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _loadSyncData();
  }

  Future<void> _loadSyncData() async {
    setState(() => _isLoading = true);
    final stats = await OfflineSyncService().getStats();
    final queue = await OfflineSyncService().getPendingQueue();
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _queue = queue;
      _isLoading = false;
    });
  }

  Future<void> _syncNow() async {
    setState(() => _isSyncing = true);
    try {
      final result = await BackendConfig().syncPendingOperations();
      await BackendConfig().fetchExamResults();
      await _loadSyncData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.remainingCount == 0
              ? AppColors.primaryGreen
              : AppColors.warningOrange,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal sinkronisasi: $error'),
          backgroundColor: AppColors.errorRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    final pendingCount = stats?.pendingQueueCount ?? 0;

    return Scaffold(
      backgroundColor: AppColors.adaptiveBg(context),
      appBar: AppBar(
        backgroundColor: AppColors.adaptiveCard(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: AppColors.adaptiveTextPrimary(context),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Status Sinkronisasi', style: AppTextStyles.subtitle1),
            Text(
              BackendConfig().connectionStatusText,
              style: AppTextStyles.caption.copyWith(fontSize: 10),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _isSyncing ? null : _loadSyncData,
            icon: const Icon(Icons.refresh, color: AppColors.primaryBlue),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStatusCard(pendingCount, stats?.lastSyncAt),
                  const SizedBox(height: 20),
                  _buildStorageStats(stats),
                  const SizedBox(height: 24),
                  _buildQueueHeader(pendingCount),
                  const SizedBox(height: 16),
                  if (_queue.isEmpty)
                    _buildEmptyQueueCard()
                  else
                    for (final item in _queue) ...[
                      _buildQueueItem(item),
                      const SizedBox(height: 12),
                    ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isSyncing ? null : _syncNow,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: _isSyncing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.sync, size: 18),
                      label: Text(
                        _isSyncing ? 'Menyinkronkan...' : 'Sinkronkan Sekarang',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: AppColors.textSecondary,
                        size: 14,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Data materi, tugas, dan hasil ujian dicache secara lokal agar tetap tersedia saat jaringan terputus.',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 10,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildStatusCard(int pendingCount, DateTime? lastSyncAt) {
    final isSynced = pendingCount == 0;
    final statusColor = isSynced
        ? AppColors.primaryGreen
        : AppColors.warningOrange;
    final lastSyncText = lastSyncAt == null
        ? 'Belum ada sinkronisasi pada sesi ini'
        : 'Terakhir sinkron: ${lastSyncAt.day}/${lastSyncAt.month}/${lastSyncAt.year} '
              '${lastSyncAt.hour.toString().padLeft(2, '0')}:${lastSyncAt.minute.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.adaptiveBorder(context),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isSynced ? Icons.cloud_done : Icons.cloud_sync,
                  color: statusColor,
                  size: 28,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isSynced ? 'Tersinkron' : '$pendingCount Tertunda',
                  style: AppTextStyles.caption.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            isSynced ? 'Semua Data Tersinkron' : 'Antrean Offline Tersimpan',
            style: AppTextStyles.headline3.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            lastSyncText,
            style: AppTextStyles.bodyText2.copyWith(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStorageStats(OfflineStats? stats) {
    final totalCached = stats?.totalCachedItems ?? 0;
    final pendingCount = stats?.pendingQueueCount ?? 0;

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.storage,
                  color: AppColors.primaryBlue,
                  size: 18,
                ),
                const SizedBox(height: 8),
                Text(
                  '$totalCached',
                  style: AppTextStyles.headline2.copyWith(fontSize: 28),
                ),
                Text(
                  'Item Cache Lokal',
                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                ),
                const SizedBox(height: 4),
                Text(
                  '${stats?.cachedMaterialsCount ?? 0} materi • ${stats?.cachedTasksCount ?? 0} tugas • ${stats?.cachedResultsCount ?? 0} hasil',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 9,
                  ),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.pending_actions,
                  color: AppColors.warningOrange,
                  size: 18,
                ),
                const SizedBox(height: 8),
                Text(
                  '$pendingCount',
                  style: AppTextStyles.headline2.copyWith(fontSize: 28),
                ),
                Text(
                  'Antrean Kirim',
                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                ),
                const SizedBox(height: 4),
                Text(
                  pendingCount == 0 ? 'Tidak ada antrean' : 'Siap dikirim',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQueueHeader(int pendingCount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Antrean Sinkronisasi ($pendingCount)',
          style: AppTextStyles.subtitle1.copyWith(fontSize: 15),
        ),
        Text(
          'Cache Persisten',
          style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildEmptyQueueCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: AppColors.primaryGreen),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Tidak ada perubahan lokal yang tertunda. Semua hasil ujian dan tugas sudah selaras.',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQueueItem(Map<String, dynamic> item) {
    final title = item['title'] as String? ?? 'Operasi Lokal';
    final createdAt = DateTime.tryParse(item['created_at']?.toString() ?? '');
    final timeLabel = createdAt == null
        ? 'Waktu tidak diketahui'
        : '${createdAt.day}/${createdAt.month}/${createdAt.year} '
              '${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}';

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
              Icons.schedule_send,
              color: AppColors.warningOrange,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.subtitle2.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  'Menunggu sinkronisasi • $timeLabel',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.warningOrange,
                    fontSize: 10,
                  ),
                ),
                if ((item['last_error'] as String?)?.isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Alasan: ${item['last_error']}',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.errorRed,
                      fontSize: 10,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
