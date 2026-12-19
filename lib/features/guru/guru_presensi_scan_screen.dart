import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';

class GuruPresensiScanScreen extends StatefulWidget {
  const GuruPresensiScanScreen({super.key});

  @override
  State<GuruPresensiScanScreen> createState() => _GuruPresensiScanScreenState();
}

class _GuruPresensiScanScreenState extends State<GuruPresensiScanScreen> {
  bool _isScanned = false;
  bool _isSaving = false;
  String _scannedResult = 'Arahkan kamera ke QR Code peserta asesi';
  bool _lastSynced = false;
  List<Map<String, dynamic>> _attendanceHistory = const [];

  @override
  void initState() {
    super.initState();
    _loadAttendanceHistory();
  }

  Future<void> _loadAttendanceHistory() async {
    final rows = await BackendConfig().fetchExamAttendance();
    if (!mounted) return;
    setState(() => _attendanceHistory = rows);
  }

  Future<void> _handleRawScan(String rawValue) async {
    if (_isScanned || _isSaving) return;

    String sessionId = 'manual-session';
    String studentUid = rawValue;
    String studentName = 'Peserta Asesi';
    String packageTitle = 'Simulasi CBT UKK';

    try {
      final decoded = jsonDecode(rawValue);
      if (decoded is Map) {
        sessionId = (decoded['session_id'] as String?) ?? sessionId;
        studentUid = (decoded['student_uid'] as String?) ?? studentUid;
        studentName = (decoded['student_name'] as String?) ?? studentName;
        packageTitle = (decoded['package_title'] as String?) ?? packageTitle;
      }
    } catch (_) {}

    setState(() {
      _isScanned = true;
      _isSaving = true;
      _scannedResult = 'Menyimpan presensi $studentName...';
    });

    final saved = await BackendConfig().recordExamAttendance(
      sessionId: sessionId,
      studentUid: studentUid,
      studentName: studentName,
      packageTitle: packageTitle,
    );
    final history = await BackendConfig().fetchExamAttendance();

    if (!mounted) return;
    final synced = saved['synced'] == true;
    setState(() {
      _isSaving = false;
      _lastSynced = synced;
      _attendanceHistory = history;
      _scannedResult =
          'Hadir: $studentName\nPaket: $packageTitle\nStatus: ${synced ? 'Tersimpan ke Supabase' : 'Tersimpan lokal (antrean sync)'}';
    });
  }

  Future<void> _confirmDeleteAttendance(Map<String, dynamic> item) async {
    final name = item['student_name']?.toString() ?? 'Peserta';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Presensi QR'),
        content: Text('Hapus catatan kehadiran "$name" dari riwayat presensi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await BackendConfig().deleteExamAttendance(
      id: item['id']?.toString(),
      sessionId: item['session_id']?.toString(),
      studentUid: item['student_uid']?.toString(),
    );
    await _loadAttendanceHistory();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Kehadiran Asesi'),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: MobileScanner(
              onDetect: (capture) {
                if (_isScanned) return;
                for (final barcode in capture.barcodes) {
                  final raw = barcode.rawValue;
                  if (raw != null && raw.isNotEmpty) {
                    _handleRawScan(raw);
                    break;
                  }
                }
              },
            ),
          ),
          Expanded(
            flex: 2,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: AppColors.adaptiveCard(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _isScanned
                          ? (_lastSynced
                                ? AppColors.successGreenBg
                                : AppColors.infoBlueBg)
                          : AppColors.adaptiveBg(context),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.adaptiveBorder(context)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          _scannedResult,
                          style: AppTextStyles.bodyText2.copyWith(
                            fontWeight: FontWeight.bold,
                            color: _isScanned
                                ? AppColors.textPrimary
                                : AppColors.adaptiveTextPrimary(context),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        if (_isScanned && !_isSaving) ...[
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryGreen,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () {
                              setState(() {
                                _isScanned = false;
                                _scannedResult =
                                    'Arahkan kamera ke QR Code peserta asesi';
                              });
                            },
                            icon: const Icon(Icons.qr_code_scanner, size: 18),
                            label: const Text('Scan Peserta Berikutnya'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Riwayat Presensi Terakhir (${_attendanceHistory.length})',
                    style: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.adaptiveTextPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: _attendanceHistory.isEmpty
                        ? Center(
                            child: Text(
                              'Belum ada presensi QR yang tercatat.',
                              style: AppTextStyles.caption,
                            ),
                          )
                        : ListView.separated(
                            itemCount: _attendanceHistory.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 8),
                            itemBuilder: (_, index) {
                              final item = _attendanceHistory[index];
                              final synced = item['synced'] == true;
                              return Row(
                                children: [
                                  Icon(
                                    synced
                                        ? Icons.cloud_done_outlined
                                        : Icons.schedule,
                                    size: 16,
                                    color: synced
                                        ? AppColors.primaryGreen
                                        : AppColors.warningOrange,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${item['student_name'] ?? 'Peserta'} • ${item['package_title'] ?? 'CBT'}',
                                      style: AppTextStyles.caption.copyWith(
                                        color: AppColors.adaptiveTextPrimary(
                                          context,
                                        ),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: AppColors.errorRed,
                                    ),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    tooltip: 'Hapus presensi',
                                    onPressed: () =>
                                        _confirmDeleteAttendance(item),
                                  ),
                                ],
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
