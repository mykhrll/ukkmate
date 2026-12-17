import 'package:flutter/material.dart';
import 'package:ukkmate/core/constants/app_version.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/core/theme/theme_service.dart';
import 'package:ukkmate/core/utils/date_formatter.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/features/auth/login_screen.dart';
import 'package:ukkmate/features/guru/guru_navigation.dart';
import 'package:ukkmate/features/chatbot/chatbot_screen.dart';

class GuruPengaturanScreen extends StatefulWidget {
  final bool embedded;

  const GuruPengaturanScreen({super.key, this.embedded = false});

  @override
  State<GuruPengaturanScreen> createState() => _GuruPengaturanScreenState();
}

class _GuruPengaturanScreenState extends State<GuruPengaturanScreen> {
  bool _offlineCaching = true;
  bool _randomizeQuestions = true;
  bool _randomizeAnswers = true;
  bool _antiCheatDetection = true;
  bool _isSyncing = false;
  String _lastSyncTime = DateFormatter.getCurrentTimeWib();
  Map<String, dynamic>? _teacherProfile;

  @override
  void initState() {
    super.initState();
    _loadTeacherProfile();
  }

  Future<void> _loadTeacherProfile() async {
    try {
      final profile = await BackendConfig().getCurrentProfile();
      if (!mounted || profile == null) return;
      setState(() => _teacherProfile = profile);
    } catch (_) {}
  }

  Future<void> _syncDatabase() async {
    setState(() {
      _isSyncing = true;
    });
    try {
      final profile = await BackendConfig().getCurrentProfile();
      if (profile == null) throw StateError('Sesi Supabase tidak aktif.');
      final results = await Future.wait([
        BackendConfig().fetchMaterials(),
        BackendConfig().fetchTasks(),
      ]);
      if (!mounted) return;
      setState(() {
        _teacherProfile = profile;
        _lastSyncTime = DateFormatter.getCurrentTimeWib();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Supabase terhubung: ${results[0].length} materi, ${results[1].length} tugas.',
          ),
          backgroundColor: AppColors.primaryGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sinkronisasi gagal: $error'),
          backgroundColor: AppColors.errorRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              const Icon(Icons.logout, color: AppColors.errorRed),
              const SizedBox(width: 8),
              Text('Keluar Akun Guru', style: AppTextStyles.headline3),
            ],
          ),
          content: Text(
            'Apakah Anda yakin ingin keluar dari portal Guru Pendamping UKKMate?',
            style: AppTextStyles.bodyText1,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Batal',
                style: AppTextStyles.buttonText.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await BackendConfig().signOut();
                } catch (error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Gagal keluar: $error')),
                    );
                  }
                  return;
                }
                if (!context.mounted) return;
                Navigator.pop(context);
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.errorRed,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text('Keluar', style: AppTextStyles.buttonText),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adaptiveBg(context),
      appBar: AppBar(
        backgroundColor: AppColors.adaptiveCard(context),
        elevation: 0,
        title: Text(
          'Pengaturan Guru',
          style: AppTextStyles.headline3.copyWith(fontWeight: FontWeight.bold),
        ),
        automaticallyImplyLeading: !widget.embedded,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProfileCard(),
            const SizedBox(height: 20),
            _buildBackendSyncCard(),
            const SizedBox(height: 20),
            _buildSectionHeader('PENGATURAN ASESMEN & CBT'),
            _buildExamSettingsCard(),
            const SizedBox(height: 20),
            _buildSectionHeader('PANDUAN & BANTUAN'),
            _buildSupportCard(),
            const SizedBox(height: 20),
            _buildSectionHeader('KEAMANAN AKUN'),
            _buildSecurityCard(),
            const SizedBox(height: 28),
            _buildLogoutButton(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: AppTextStyles.caption.copyWith(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildProfileCard() {
    final nama = (_teacherProfile?['nama'] as String?)?.trim();
    final nip = (_teacherProfile?['nip'] as String?)?.trim();
    final email = (_teacherProfile?['email'] as String?)?.trim();
    final avatarUrl = _teacherProfile?['avatar_url'] as String?;

    final displayName = (nama != null && nama.isNotEmpty)
        ? nama
        : 'Guru Pendamping UKK';
    final displayIdentity = (nip != null && nip.isNotEmpty)
        ? 'NIP: $nip'
        : (email != null && email.isNotEmpty)
        ? email
        : 'Portal Guru UKKMate';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryBlue, width: 2),
              image: DecorationImage(
                image: avatarUrl != null
                    ? NetworkImage(avatarUrl)
                    : AssetImage(
                        BackendConfig.defaultAvatarAsset(
                          _teacherProfile?['jenis_kelamin'] as String?,
                        ),
                      ) as ImageProvider,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        displayName,
                        style: AppTextStyles.subtitle1.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.verified,
                      color: AppColors.primaryGreen,
                      size: 18,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  displayIdentity,
                  style: AppTextStyles.caption.copyWith(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Guru Pendamping • Asesor LSP-P1',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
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

  Widget _buildBackendSyncCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.cloud_sync_outlined,
                      color: AppColors.primaryBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Database Backend',
                        style: AppTextStyles.subtitle2.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        BackendConfig().connectionStatusText,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primaryGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.successGreenBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Siap Sinkron',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.successGreenText,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Terakhir sinkron: $_lastSyncTime',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              InkWell(
                onTap: _isSyncing ? null : _syncDatabase,
                child: Row(
                  children: [
                    if (_isSyncing)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primaryBlue,
                        ),
                      )
                    else
                      const Icon(
                        Icons.refresh,
                        size: 16,
                        color: AppColors.primaryBlue,
                      ),
                    const SizedBox(width: 4),
                    Text(
                      _isSyncing ? 'Menyinkronkan...' : 'Sinkronkan',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.primaryBlue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text('Cache Offline Cepat', style: AppTextStyles.bodyText2),
            subtitle: Text(
              'Simpan lembar soal & nilai di perangkat saat jaringan lambat',
              style: AppTextStyles.caption,
            ),
            value: _offlineCaching,
            activeThumbColor: AppColors.primaryBlue,
            onChanged: (val) => setState(() => _offlineCaching = val),
          ),
        ],
      ),
    );
  }

  Widget _buildExamSettingsCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: Column(
        children: [
          SwitchListTile(
            title: Text(
              'Acak Urutan Butir Soal',
              style: AppTextStyles.bodyText1,
            ),
            subtitle: Text(
              'Mencegah kecurangan antar siswa yang duduk berdekatan',
              style: AppTextStyles.caption,
            ),
            value: _randomizeQuestions,
            activeThumbColor: AppColors.primaryBlue,
            onChanged: (val) => setState(() => _randomizeQuestions = val),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: Text(
              'Acak Opsi Pilihan Jawaban (A-E)',
              style: AppTextStyles.bodyText1,
            ),
            subtitle: Text(
              'Opsi jawaban diacak secara matematis untuk tiap peserta',
              style: AppTextStyles.caption,
            ),
            value: _randomizeAnswers,
            activeThumbColor: AppColors.primaryBlue,
            onChanged: (val) => setState(() => _randomizeAnswers = val),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: Text(
              'Deteksi Keluar Layar (Anti-Cheat)',
              style: AppTextStyles.bodyText1,
            ),
            subtitle: Text(
              'Beri peringatan atau kunci lembar ujian jika siswa membuka aplikasi lain',
              style: AppTextStyles.caption,
            ),
            value: _antiCheatDetection,
            activeThumbColor: AppColors.primaryBlue,
            onChanged: (val) => setState(() => _antiCheatDetection = val),
          ),
        ],
      ),
    );
  }

  Widget _buildSupportCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(
              Icons.menu_book_outlined,
              color: AppColors.primaryBlue,
            ),
            title: Text(
              'Panduan & Petunjuk Menu Guru',
              style: AppTextStyles.bodyText1,
            ),
            subtitle: Text(
              'Buka kembali tur interaktif menu portal guru',
              style: AppTextStyles.caption,
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 14),
            onTap: () {
              GuruNavigation.startTour(context);
            },
          ),
          const Divider(height: 1),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: ThemeService().themeModeNotifier,
            builder: (context, mode, _) => ListTile(
              leading: const Icon(
                Icons.brightness_6_outlined,
                color: AppColors.primaryBlue,
              ),
              title: Text('Tema Aplikasi', style: AppTextStyles.bodyText1),
              subtitle: Text(
                'Mode saat ini: ${ThemeService().labelFor(mode)}',
                style: AppTextStyles.caption,
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 14),
              onTap: () => ThemeService().showThemePickerDialog(context),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.smart_toy_outlined,
              color: AppColors.primaryBlue,
            ),
            title: Text(
              'Tanya UKKMate AI Assistant',
              style: AppTextStyles.bodyText1,
            ),
            subtitle: Text(
              'Asisten cerdas untuk bank soal dan modul UKK',
              style: AppTextStyles.caption,
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 14),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChatBotScreen()),
              );
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.info_outline,
              color: AppColors.textSecondary,
            ),
            title: Text('Tentang UKKMate Guru', style: AppTextStyles.bodyText1),
            subtitle: Text(
              'Versi ${AppVersion.name} • Standar BNSP & Dapodik',
              style: AppTextStyles.caption,
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 14),
            onTap: () {
              showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Tentang UKKMate Guru'),
                  content: const Text(
                    'UKKMate Portal Guru Pendamping\n'
                    'Versi ${AppVersion.full}\n\n'
                    'Aplikasi simulasi CBT, bank soal kejuruan RPL & TKJ, '
                    'presensi QR Code, dan pemantauan kesiapan UKK SMK.',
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
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: Column(
        children: [
          ListTile(
            leading: Icon(
              Icons.lock_outline,
              color: AppColors.adaptiveTextPrimary(context),
            ),
            title: Text('Ubah Kata Sandi NIP', style: AppTextStyles.bodyText1),
            subtitle: Text(
              'Perbarui keamanan akses portal guru Anda',
              style: AppTextStyles.caption,
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 14),
            onTap: () async {
              final email =
                  (_teacherProfile?['email'] as String?)?.trim() ??
                  BackendConfig().currentUser?.email ??
                  '';
              if (email.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Email akun guru belum tersedia.'),
                    backgroundColor: AppColors.errorRed,
                  ),
                );
                return;
              }
              try {
                await BackendConfig().sendPasswordResetEmail(email);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Tautan ubah kata sandi telah dikirim ke $email',
                    ),
                    backgroundColor: AppColors.primaryGreen,
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Gagal mengirim email reset: $e'),
                    backgroundColor: AppColors.errorRed,
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _showLogoutDialog,
        icon: const Icon(Icons.logout, color: AppColors.errorRed, size: 18),
        label: Text(
          'Keluar dari Akun Guru Pendamping',
          style: AppTextStyles.buttonText.copyWith(
            color: AppColors.errorRed,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColors.errorRed),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
