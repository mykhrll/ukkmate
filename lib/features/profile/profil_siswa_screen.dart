import 'package:flutter/material.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';

class ProfilSiswaScreen extends StatefulWidget {
  const ProfilSiswaScreen({super.key});

  @override
  State<ProfilSiswaScreen> createState() => _ProfilSiswaScreenState();
}

class _ProfilSiswaScreenState extends State<ProfilSiswaScreen> {
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _nisnController = TextEditingController();
  Map<String, dynamic>? _profile;
  String? _selectedMajor;
  String? _selectedGender;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _nisnController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile({bool showFeedback = false}) async {
    setState(() => _isLoading = true);
    try {
      final profile = await BackendConfig().getCurrentProfile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _namaController.text = (profile?['nama'] as String?) ?? '';
        _nisnController.text = (profile?['nisn'] as String?) ?? '';
        final major = (profile?['major'] as String?)?.trim().toUpperCase();
        _selectedMajor = (major == 'RPL' || major == 'TKJ') ? major : null;
        final gender = (profile?['jenis_kelamin'] as String?)?.trim().toUpperCase();
        _selectedGender = (gender == 'L' || gender == 'P') ? gender : null;
      });
      if (showFeedback) {
        _showMessage(
          'Data profil & NISN berhasil disinkronkan.',
          isError: false,
        );
      }
    } catch (error) {
      if (showFeedback && mounted) {
        _showMessage('Gagal memuat profil: $error', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveChanges() async {
    setState(() => _isSaving = true);
    try {
      final updated = await BackendConfig().updateProfile(
        nama: _namaController.text,
        nisn: _nisnController.text,
        major: _selectedMajor,
        jenisKelamin: _selectedGender,
      );
      if (!mounted) return;
      setState(() => _profile = updated);
      _showMessage('Perubahan profil berhasil disimpan.', isError: false);
    } catch (error) {
      if (mounted) {
        _showMessage('Gagal menyimpan perubahan: $error', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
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
    final avatarUrl = _profile?['avatar_url'] as String?;
    final ImageProvider<Object> avatar = avatarUrl != null
        ? NetworkImage(avatarUrl)
        : AssetImage(
            BackendConfig.defaultAvatarAsset(
              _selectedGender ?? (_profile?['jenis_kelamin'] as String?),
            ),
          );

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
        title: Text(
          'Profil Siswa & Validasi NISN',
          style: AppTextStyles.subtitle1,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 16,
              backgroundImage: avatar,
              backgroundColor: AppColors.borderLight,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    color: AppColors.adaptiveCard(context),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        _buildTopBadge(
                          Icons.link,
                          'Sinkronisasi Firebase & Supabase',
                          AppColors.primaryGreen,
                        ),
                        const Spacer(),
                        _buildSmallTag('SMK'),
                        const SizedBox(width: 6),
                        _buildSmallTag('RPL/TKJ'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildProfileAvatar(avatar),
                  const SizedBox(height: 24),
                  _buildEditableSection(),
                  const SizedBox(height: 16),
                  _buildAcademicDataSection(),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _isSaving ? null : _saveChanges,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryBlue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.save, size: 18),
                            label: Text(
                              _isSaving ? 'Menyimpan...' : 'Simpan Perubahan',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _loadProfile(showFeedback: true),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primaryBlue,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              side: const BorderSide(
                                color: AppColors.borderLight,
                              ),
                            ),
                            icon: const Icon(Icons.sync, size: 18),
                            label: const Text(
                              'Sinkronisasi Ulang Data NISN',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildTopBadge(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(
            text,
            style: AppTextStyles.caption.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.backgroundDark,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: AppTextStyles.caption.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _buildProfileAvatar(ImageProvider<Object> avatar) {
    final nama = (_profile?['nama'] as String?)?.trim();
    final nisn = (_profile?['nisn'] as String?)?.trim();
    final hasNisn = nisn != null && nisn.isNotEmpty;

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.primaryBlue.withValues(alpha: 0.3),
              width: 3,
            ),
          ),
          child: CircleAvatar(radius: 48, backgroundImage: avatar),
        ),
        const SizedBox(height: 12),
        Text(
          (nama != null && nama.isNotEmpty) ? nama : 'Nama belum diatur',
          style: AppTextStyles.headline3,
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              hasNisn ? Icons.verified : Icons.info_outline,
              color: hasNisn ? AppColors.primaryGreen : AppColors.warningOrange,
              size: 16,
            ),
            const SizedBox(width: 4),
            Text(
              hasNisn ? 'NISN Terdaftar' : 'Lengkapi 10 Digit NISN',
              style: AppTextStyles.caption.copyWith(
                color: hasNisn
                    ? AppColors.primaryGreen
                    : AppColors.warningOrange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'NISN: ${hasNisn ? nisn : '-'}',
          style: AppTextStyles.bodyText2.copyWith(
            fontFamily: 'monospace',
            fontSize: 13,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  Widget _buildEditableSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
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
            Text(
              'Biodata Terhubung Akun',
              style: AppTextStyles.subtitle1.copyWith(fontSize: 16),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _namaController,
              decoration: InputDecoration(
                labelText: 'Nama Lengkap',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nisnController,
              keyboardType: TextInputType.number,
              maxLength: 10,
              decoration: InputDecoration(
                labelText: 'NISN (10 Digit)',
                hintText: 'Contoh: 0064829102',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Kompetensi Keahlian',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final major in const ['RPL', 'TKJ']) ...[
                  if (major == 'TKJ') const SizedBox(width: 10),
                  Expanded(
                    child: ChoiceChip(
                      label: Center(
                        child: Text(
                          major == 'RPL'
                              ? 'RPL (Perangkat Lunak)'
                              : 'TKJ (Jaringan)',
                        ),
                      ),
                      selected: _selectedMajor == major,
                      onSelected: (_) =>
                          setState(() => _selectedMajor = major),
                      selectedColor: AppColors.primaryBlue,
                      backgroundColor: AppColors.adaptiveSurface(context),
                      showCheckmark: false,
                      labelStyle: TextStyle(
                        color: _selectedMajor == major
                            ? Colors.white
                            : AppColors.adaptiveTextPrimary(context),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: _selectedMajor == major
                              ? AppColors.primaryBlue
                              : AppColors.adaptiveBorder(context),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Jenis Kelamin',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final gender in const ['L', 'P']) ...[
                  if (gender == 'P') const SizedBox(width: 10),
                  Expanded(
                    child: ChoiceChip(
                      label: Center(
                        child: Text(
                          gender == 'L' ? 'Laki-laki' : 'Perempuan',
                        ),
                      ),
                      selected: _selectedGender == gender,
                      onSelected: (_) =>
                          setState(() => _selectedGender = gender),
                      selectedColor: AppColors.primaryBlue,
                      backgroundColor: AppColors.adaptiveSurface(context),
                      showCheckmark: false,
                      labelStyle: TextStyle(
                        color: _selectedGender == gender
                            ? Colors.white
                            : AppColors.adaptiveTextPrimary(context),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: _selectedGender == gender
                              ? AppColors.primaryBlue
                              : AppColors.adaptiveBorder(context),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAcademicDataSection() {
    final email = (_profile?['email'] as String?) ?? '-';
    final role = (_profile?['role'] as String?) ?? 'siswa';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.adaptiveCard(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.adaptiveBorder(context)),
        ),
        child: Column(
          children: [
            _buildAcademicRow('Email Terdaftar', email),
            const Divider(
              height: 1,
              indent: 20,
              endIndent: 20,
              color: AppColors.borderLight,
            ),
            _buildAcademicRow('Peran Akun', role.toUpperCase()),
            const Divider(
              height: 1,
              indent: 20,
              endIndent: 20,
              color: AppColors.borderLight,
            ),
            _buildAcademicRow(
              'Status Penyimpanan',
              'Cloud Supabase + Cache Lokal',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAcademicRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.subtitle2.copyWith(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
