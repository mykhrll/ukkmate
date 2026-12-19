import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/core/widgets/miko_mascot_widget.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/services/session_cookie_service.dart';
import 'package:ukkmate/features/guru/guru_navigation.dart';
import 'package:ukkmate/features/navigation/main_navigation.dart';

class LoginScreen extends StatefulWidget {
  final bool initialIsLogin;
  const LoginScreen({super.key, this.initialIsLogin = true});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late bool _isLogin;
  bool _obscureLoginPassword = true;
  bool _obscureRegisterPassword = true;
  bool _obscureRegisterConfirmPassword = true;
  bool _agreeTerms = false;
  bool _rememberIdentifier = true;
  bool _isSubmitting = false;
  bool _waitingForOAuth = false;
  bool _didNavigate = false;
  String _selectedMajor = 'RPL';
  String _selectedGender = 'L';
  StreamSubscription? _authSubscription;

  final TextEditingController _nisnController = TextEditingController();
  final TextEditingController _loginIdController = TextEditingController();
  final TextEditingController _loginPasswordController =
      TextEditingController();
  final TextEditingController _registerNameController = TextEditingController();
  final TextEditingController _registerEmailController =
      TextEditingController();
  final TextEditingController _registerPasswordController =
      TextEditingController();
  final TextEditingController _registerConfirmPasswordController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    _isLogin = widget.initialIsLogin;
    _loadRememberedIdentifier();
    if (BackendConfig().isInitialized) {
      _authSubscription = BackendConfig().authStateChanges.listen((user) {
        if (user != null && !_isSubmitting && !_waitingForOAuth) {
          unawaited(_openForCurrentUser());
        }
      });
    }
  }

  Future<void> _loadRememberedIdentifier() async {
    final saved = await SessionCookieService().getLastLoginIdentifier();
    if (!mounted || saved == null) return;
    if (_loginIdController.text.isEmpty) {
      setState(() => _loginIdController.text = saved);
    }
  }

  @override
  void dispose() {
    _nisnController.dispose();
    _loginIdController.dispose();
    _loginPasswordController.dispose();
    _registerEmailController.dispose();
    _registerNameController.dispose();
    _registerPasswordController.dispose();
    _registerConfirmPasswordController.dispose();
    _authSubscription?.cancel();
    super.dispose();
  }

  void _showAuthMessage(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.errorRed : AppColors.primaryGreen,
      ),
    );
  }

  String _authErrorMessage(Object error, {required String action}) {
    if (error is PostgrestException &&
        (error.code == 'PGRST301' ||
            error.message.toLowerCase().contains('no suitable key'))) {
      if (action == 'daftar') {
        return 'Akun Firebase sudah dibuat, tetapi profil UKKMate belum tersimpan. '
            'Aktifkan Firebase Third-Party Auth pada proyek Supabase “ukkmate”, '
            'lalu masuk dengan email ini.';
      }
      return 'Firebase berhasil memeriksa akun, tetapi Supabase belum menerima '
          'token Firebase. Aktifkan Firebase Third-Party Auth pada proyek '
          'Supabase “ukkmate”.';
    }

    if (error is firebase_auth.FirebaseAuthException) {
      return switch (error.code) {
        'email-already-in-use' => 'Email ini sudah terdaftar. Silakan masuk atau gunakan Lupa Kata Sandi.',
        'invalid-email' => 'Format email tidak valid.',
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'Email atau kata sandi salah.',
        'weak-password' =>
          'Kata sandi terlalu lemah. Gunakan minimal 8 karakter.',
        'network-request-failed' =>
          'Koneksi internet bermasalah. Periksa jaringan lalu coba lagi.',
        'operation-not-allowed' =>
          'Metode masuk ini belum diaktifkan pada Firebase Authentication.',
        _ =>
          'Firebase gagal memproses $action (${error.code}). Coba lagi atau '
              'hubungi pengelola aplikasi.',
      };
    }

    if (error is PlatformException) {
      final msg = '${error.code} ${error.message ?? ''}'.trim();
      if (msg.contains('10') || msg.contains('sign_in_failed')) {
        return 'Google Sign-In gagal ($msg). Pastikan SHA-1 signing certificate '
            '& Web Client ID di Firebase/google-services.json cocok dengan APK ini.';
      }
      return 'Gagal $action ($msg).';
    }

    if (error is StateError) {
      return error.message;
    }

    if (error is PostgrestException) {
      return 'Gagal $action di Supabase (${error.code ?? error.message}).';
    }

    return 'Gagal $action: $error';
  }

  Future<void> _openForCurrentUser({String? role}) async {
    if (_didNavigate || !mounted) return;
    try {
      final profile = await BackendConfig().getCurrentProfile();
      if (!mounted) return;
      final currentRole = role ?? profile?['role'] as String?;
      if (currentRole == null) {
        _showAuthMessage(
          'Profil belum tersedia. Jalankan migration Firebase Auth bridge dan aktifkan Third-Party Auth di Supabase.',
        );
        return;
      }
      _didNavigate = true;
      final destination = currentRole == 'guru' || currentRole == 'admin'
          ? const GuruNavigation(initialIndex: 0)
          : const MainNavigation();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => destination),
        (route) => false,
      );
    } catch (error) {
      _showAuthMessage(_authErrorMessage(error, action: 'memuat profil akun'));
    }
  }

  Future<void> _handleLogin() async {
    final identifier = _loginIdController.text.trim();
    final password = _loginPasswordController.text;
    final isEmail = identifier.contains('@');
    final isNisnOrNip =
        RegExp(r'^\d{10}$').hasMatch(identifier) ||
        RegExp(r'^\d{18}$').hasMatch(identifier);

    if (!isEmail && !isNisnOrNip) {
      _showAuthMessage(
        'Masukkan Email, 10 digit NISN Siswa, atau 18 digit NIP Guru yang terdaftar.',
      );
      return;
    }
    if (password.isEmpty) {
      _showAuthMessage('Masukkan kata sandi.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final role = await BackendConfig().signInWithEmail(
        email: identifier,
        password: password,
      );
      TextInput.finishAutofillContext();
      if (_rememberIdentifier) {
        await SessionCookieService().saveLastLoginIdentifier(identifier);
      } else {
        await SessionCookieService().clearLastLoginIdentifier();
      }
      await _openForCurrentUser(role: role);
    } catch (error) {
      _showAuthMessage(_authErrorMessage(error, action: 'masuk'));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _handleRegister() async {
    final nisn = _nisnController.text.trim();
    final nama = _registerNameController.text.trim();
    final email = _registerEmailController.text.trim();
    final password = _registerPasswordController.text;
    final confirm = _registerConfirmPasswordController.text;

    if (!RegExp(r'^\d{10}$').hasMatch(nisn)) {
      _showAuthMessage('NISN harus terdiri dari 10 digit.');
      return;
    }
    if (nama.isEmpty) {
      _showAuthMessage('Masukkan nama lengkap.');
      return;
    }
    if (!email.contains('@')) {
      _showAuthMessage('Masukkan alamat email yang valid.');
      return;
    }
    if (!_agreeTerms) {
      _showAuthMessage('Harap setujui ketentuan etika uji sertifikasi.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final hasSession = await BackendConfig().registerUser(
        nisn: nisn,
        nama: nama,
        email: email,
        password: password,
        confirmPassword: confirm,
        major: _selectedMajor,
        jenisKelamin: _selectedGender,
      );
      if (!mounted) return;
      if (hasSession) {
        _showAuthMessage('Akun berhasil dibuat.', isError: false);
        await _openForCurrentUser(role: 'siswa');
      } else {
        setState(() => _isLogin = true);
        _showAuthMessage(
          'Pendaftaran berhasil. Periksa email untuk konfirmasi sebelum masuk.',
          isError: false,
        );
      }
    } catch (error) {
      _showAuthMessage(_authErrorMessage(error, action: 'daftar'));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adaptiveBg(context),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildTabBar(),
              const SizedBox(height: 24),
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 250),
                crossFadeState: _isLogin
                    ? CrossFadeState.showFirst
                    : CrossFadeState.showSecond,
                firstChild: _buildLoginContent(),
                secondChild: _buildRegisterContent(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/logo.jpeg',
                width: 44,
                height: 44,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('UKKMate', style: AppTextStyles.headline3),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'SMK',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                Text('SMK BISA HEBAT', style: AppTextStyles.caption),
              ],
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.successGreenBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.primaryGreen.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.primaryGreen,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Dapodik API Terhubung',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.successGreenText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = (constraints.maxWidth - 8) / 2;
          return Stack(
            children: [
              // Smooth sliding blue indicator pill
              AnimatedPositioned(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOutCubic,
                left: _isLogin ? 4 : tabWidth + 4,
                top: 4,
                bottom: 4,
                width: tabWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryBlue.withValues(alpha: 0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              // Tab buttons
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        if (!_isLogin) {
                          setState(() {
                            _isLogin = true;
                          });
                        }
                      },
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: AppTextStyles.buttonText.copyWith(
                            color: _isLogin
                                ? Colors.white
                                : AppColors.textSecondary,
                            fontWeight: _isLogin
                                ? FontWeight.bold
                                : FontWeight.w600,
                            fontSize: 14,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.login,
                                color: _isLogin
                                    ? Colors.white
                                    : AppColors.textSecondary,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              const Text('Masuk Akun'),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        if (_isLogin) {
                          setState(() {
                            _isLogin = false;
                          });
                        }
                      },
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: AppTextStyles.buttonText.copyWith(
                            color: !_isLogin
                                ? Colors.white
                                : AppColors.textSecondary,
                            fontWeight: !_isLogin
                                ? FontWeight.bold
                                : FontWeight.w600,
                            fontSize: 14,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.person_add_alt_1_outlined,
                                color: !_isLogin
                                    ? Colors.white
                                    : AppColors.textSecondary,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              const Text('Daftar Akun Baru'),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  // ===================== LOGIN VIEW =====================
  Widget _buildLoginContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Portal Masuk UKKMate', style: AppTextStyles.headline1),
        const SizedBox(height: 8),
        Text(
          'Satu pintu akses terpadu bagi Siswa Uji Kompetensi Keahlian & Guru Pendamping SMK',
          style: AppTextStyles.bodyText1.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 24),
        _buildLoginInfoCard(),
        const SizedBox(height: 24),
        _buildLoginForm(),
        const SizedBox(height: 28),
        _buildLoginFooter(),
      ],
    );
  }

  Widget _buildLoginInfoCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primaryBlue.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryBlue.withValues(alpha: 0.1)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppColors.primaryBlue,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'PANDUAN IDENTITAS MASUK',
                    style: AppTextStyles.bodyText2.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      color: AppColors.primaryGreen,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Deteksi Otomatis',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.primaryGreen,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildInfoItem(
            icon: Icons.school_outlined,
            iconColor: AppColors.primaryBlue,
            iconBgColor: AppColors.primaryBlue.withValues(alpha: 0.1),
            title: 'Siswa SMK (10 Digit NISN)',
            desc: 'Otomatis membuka simulasi CBT, bank soal kejuruan sesuai data sekolah, dan latihan mandiri UKK.',
          ),
          const SizedBox(height: 12),
          _buildInfoItem(
            icon: Icons.assignment_ind_outlined,
            iconColor: AppColors.primaryGreen,
            iconBgColor: AppColors.primaryGreen.withValues(alpha: 0.1),
            title: 'Guru Pendamping (18 Digit NIP)',
            desc: 'Masuk untuk verifikasi peserta, pemantauan nilai ujian siswa, rombel binaan, dan penilaian lab.',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String desc,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.adaptiveBorder(context).withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.bodyText1.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(desc, style: AppTextStyles.bodyText2),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginForm() {
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
        Row(
          children: [
            Icon(
              Icons.badge_outlined,
              color: AppColors.adaptiveTextPrimary(context),
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Email Akun',
                style: AppTextStyles.bodyText1.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.successGreenBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    color: AppColors.successGreenText,
                    size: 12,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Deteksi Peran Otomatis',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.successGreenText,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _loginIdController,
          autofillHints: const [AutofillHints.username, AutofillHints.email],
          style: TextStyle(color: AppColors.adaptiveTextPrimary(context)),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.adaptiveSurface(context),
            hintText: 'Masukkan Email, 10 digit NISN, atau 18 digit NIP',
            hintStyle: AppTextStyles.bodyText1.copyWith(
              color: AppColors.adaptiveTextSecondary(context),
            ),
            prefixIcon: const Icon(Icons.pin_outlined),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.borderLight),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.borderLight),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.primaryBlue),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  Icons.vpn_key_outlined,
                  color: AppColors.adaptiveTextPrimary(context),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Kata Sandi',
                  style: AppTextStyles.bodyText1.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            InkWell(
              onTap: _showForgotPasswordDialog,
              child: Text(
                'Lupa Kata Sandi?',
                style: AppTextStyles.bodyText2.copyWith(
                  color: AppColors.primaryBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _loginPasswordController,
          obscureText: _obscureLoginPassword,
          autofillHints: const [AutofillHints.password],
          style: TextStyle(color: AppColors.adaptiveTextPrimary(context)),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.adaptiveSurface(context),
            hintText: 'Masukkan kata sandi akun',
            hintStyle: AppTextStyles.bodyText1.copyWith(
              color: AppColors.adaptiveTextSecondary(context),
            ),
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(
                _obscureLoginPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              onPressed: () {
                setState(() {
                  _obscureLoginPassword = !_obscureLoginPassword;
                });
              },
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.borderLight),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.borderLight),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.primaryBlue),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: _rememberIdentifier,
                onChanged: (v) =>
                    setState(() => _rememberIdentifier = v ?? true),
                activeColor: AppColors.primaryBlue,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: () =>
                    setState(() => _rememberIdentifier = !_rememberIdentifier),
                child: Text(
                  'Ingat Email / NISN / NIP di perangkat ini',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.adaptiveTextSecondary(context),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _handleLogin,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Masuk ke UKKMate', style: AppTextStyles.buttonText),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward, color: Colors.white, size: 18),
              ],
            ),
          ),
        ),
        _buildGoogleButton(isLogin: true),
      ],
      ),
    );
  }

  Widget _buildLoginFooter() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Belum terdaftar di sistem UKKMate? ',
              style: AppTextStyles.bodyText2,
            ),
            GestureDetector(
              onTap: () {
                setState(() {
                  _isLogin = false;
                });
              },
              child: Text(
                'Daftar Akun Baru',
                style: AppTextStyles.bodyText2.copyWith(
                  color: AppColors.primaryBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              setState(() => _isLogin = true);
              _showAuthMessage(
                'Gunakan email akun guru. Akses portal ditentukan oleh role akun.',
                isError: false,
              );
            },
            icon: const Icon(
              Icons.verified_user_outlined,
              color: AppColors.primaryGreen,
              size: 18,
            ),
            label: Text(
              'Akun guru? Masuk dengan email terdaftar',
              style: AppTextStyles.bodyText2.copyWith(
                color: AppColors.successGreenText,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.successGreenBg.withValues(alpha: 0.5),
              side: BorderSide.none,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGoogleButton({required bool isLogin}) {
    return Column(
      children: [
        const SizedBox(height: 18),
        Row(
          children: [
            const Expanded(child: Divider(color: AppColors.borderLight)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: Text(
                isLogin ? 'atau masuk dengan' : 'atau daftar dengan',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const Expanded(child: Divider(color: AppColors.borderLight)),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _handleGoogleAuth,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.adaptiveCard(context),
              side: BorderSide(color: AppColors.adaptiveBorder(context)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildGoogleLogo(),
                const SizedBox(width: 12),
                Text(
                  isLogin
                      ? 'Masuk dengan Akun Google'
                      : 'Daftar dengan Akun Google',
                  style: AppTextStyles.bodyText1.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.adaptiveTextPrimary(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGoogleLogo() {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.8)),
      ),
      child: Center(
        child: Text(
          'G',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: Colors.blue.shade700,
            fontFamily: 'sans-serif',
          ),
        ),
      ),
    );
  }

  Future<void> _handleGoogleAuth() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _waitingForOAuth = true;
    });
    try {
      final role = await BackendConfig().signInWithGoogle();
      _waitingForOAuth = false;
      if (role == null) {
        _showAuthMessage('Pemilihan akun Google dibatalkan.', isError: false);
      } else {
        await _openForCurrentUser(role: role);
      }
    } catch (error) {
      _waitingForOAuth = false;
      _showAuthMessage(_authErrorMessage(error, action: 'Google Sign-In'));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showForgotPasswordDialog() {
    final TextEditingController emailController = TextEditingController();
    bool isSending = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            MediaQuery.viewInsetsOf(ctx).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reset kata sandi', style: AppTextStyles.headline3),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email akun',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSending
                      ? null
                      : () async {
                          final email = emailController.text.trim();
                          if (!email.contains('@')) {
                            _showAuthMessage('Masukkan email yang valid.');
                            return;
                          }
                          setModalState(() => isSending = true);
                          try {
                            await BackendConfig().sendPasswordResetEmail(email);
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            _showAuthMessage(
                              'Jika email terdaftar, tautan reset akan dikirim.',
                              isError: false,
                            );
                          } catch (error) {
                            if (!ctx.mounted) return;
                            setModalState(() => isSending = false);
                            _showAuthMessage(
                              'Gagal meminta reset kata sandi: $error',
                            );
                          }
                        },
                  child: isSending
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Kirim Tautan Reset'),
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(emailController.dispose);
  }

  // ===================== REGISTER VIEW =====================
  Widget _buildRegisterContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Daftar Akun Siswa Baru', style: AppTextStyles.headline1),
        const SizedBox(height: 8),
        Text(
          'Pendaftaran akun mandiri peserta uji sertifikasi kompetensi keahlian SMK',
          style: AppTextStyles.bodyText1.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.adaptiveCard(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.primaryBlue.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              const MikoMascotWidget(size: 76, showShadow: false),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kenalan dengan Miko! 👋',
                      style: AppTextStyles.subtitle1.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.adaptiveTextPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Miko adalah maskot & asisten AI UKKMate yang siap menemani belajar, latihan soal, dan persiapan UKK kamu!',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.adaptiveTextSecondary(context),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildRegisterSyncCard(),
        const SizedBox(height: 24),
        _buildRegisterForm(),
        const SizedBox(height: 28),
        _buildRegisterFooter(),
      ],
    );
  }

  Widget _buildRegisterSyncCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primaryBlue,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sinkronisasi Otomatis NISN',
                  style: AppTextStyles.subtitle1.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Profil Supabase',
                    style: AppTextStyles.caption.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Cukup masukkan 10 digit NISN resmi Anda. Nama lengkap, sekolah induk, dan kompetensi keahlian (RPL/TKJ) akan otomatis terverifikasi tanpa perlu input manual yang berulang.',
                  style: AppTextStyles.bodyText2.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterForm() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Nomor Induk Siswa Nasional (NISN) *',
                style: AppTextStyles.subtitle2,
              ),
              Text(
                '${_nisnController.text.length}/10 digit',
                style: AppTextStyles.bodyText2.copyWith(
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nisnController,
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  style: TextStyle(color: AppColors.adaptiveTextPrimary(context)),
                  onChanged: (val) => setState(() {}),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.adaptiveSurface(context),
                    counterText: '',
                    hintText: 'Contoh: 0064829102',
                    hintStyle: AppTextStyles.bodyText1.copyWith(
                      color: AppColors.adaptiveTextSecondary(context),
                    ),
                    prefixIcon: const Icon(Icons.badge_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: AppColors.adaptiveBorder(context),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: AppColors.adaptiveBorder(context),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () async {
                  final nisn = _nisnController.text.trim();
                  if (!RegExp(r'^\d{10}$').hasMatch(nisn)) {
                    _showAuthMessage('Masukkan 10 digit NISN terlebih dahulu.');
                    return;
                  }
                  final found = await BackendConfig().lookupNisnRegistry(nisn);
                  if (!mounted) return;
                  if (found != null) {
                    setState(() {
                      if ((found['nama'] as String?)?.isNotEmpty == true) {
                        _registerNameController.text = found['nama'] as String;
                      }
                      final m = (found['major'] as String?)?.toUpperCase();
                      if (m == 'RPL' || m == 'TKJ') _selectedMajor = m!;
                      final g = (found['jenis_kelamin'] as String?)?.toUpperCase();
                      if (g == 'L' || g == 'P') _selectedGender = g!;
                    });
                    _showAuthMessage(
                      'Data NISN ditemukan: ${found['nama']} (${found['major']} • ${found['jenis_kelamin'] == 'P' ? 'Perempuan' : 'Laki-laki'}).',
                      isError: false,
                    );
                  } else {
                    _showAuthMessage(
                      'NISN belum terdaftar di tabel sekolah. Silakan pilih Jurusan & Jenis Kelamin secara manual.',
                      isError: false,
                    );
                  }
                },
                icon: const Icon(
                  Icons.check_circle_outline,
                  color: Colors.white,
                  size: 18,
                ),
                label: Text(
                  'Cek Validasi',
                  style: AppTextStyles.buttonText.copyWith(fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Pastikan 10 digit NISN terdaftar aktif di Dapodik Kemendikbudristek.',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 16),
          Text('Kompetensi Keahlian *', style: AppTextStyles.subtitle2),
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
                    onSelected: (_) => setState(() => _selectedMajor = major),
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
          const SizedBox(height: 16),
          Text('Jenis Kelamin *', style: AppTextStyles.subtitle2),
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
          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Nama Lengkap Siswa', style: AppTextStyles.subtitle2),
              Row(
                children: [
                  const Icon(
                    Icons.bolt,
                    color: AppColors.primaryGreen,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Nama pada profil akun',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _registerNameController,
            style: TextStyle(color: AppColors.adaptiveTextPrimary(context)),
            decoration: InputDecoration(
              hintText: 'Masukkan nama lengkap',
              hintStyle: AppTextStyles.bodyText1.copyWith(
                color: AppColors.adaptiveTextSecondary(context),
                fontWeight: FontWeight.w500,
              ),
              prefixIcon: const Icon(Icons.person_outline),
              filled: true,
              fillColor: AppColors.adaptiveSurface(context),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.adaptiveBorder(context)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.adaptiveBorder(context)),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.adaptiveBorder(context)),
              ),
            ),
          ),
          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Kompetensi Keahlian', style: AppTextStyles.subtitle2),
                ],
              ),
              Row(
                children: [
                  const Icon(
                    Icons.sync,
                    color: AppColors.primaryGreen,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Data profil',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.adaptiveSurface(context),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.adaptiveBorder(context)),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      'RPL',
                      style: AppTextStyles.subtitle1.copyWith(
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Rekayasa Perangkat Lunak',
                              style: AppTextStyles.subtitle2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGreen.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Terverifikasi',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.primaryGreen,
                                fontSize: 8,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Program Keahlian SMK 3 Tahun Sesuai Dapodik',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.verified,
                  color: AppColors.primaryGreen,
                  size: 20,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Jenis Kelamin & Avatar', style: AppTextStyles.subtitle2),
              Row(
                children: [
                  const Icon(
                    Icons.sync,
                    color: AppColors.primaryGreen,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Avatar pilihan awal',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.adaptiveSurface(context),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.adaptiveBorder(context)),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/pp_default_laki-laki.jpg',
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Laki-laki', style: AppTextStyles.subtitle2),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.adaptiveBorder(context),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Avatar Default Terassign',
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 8,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Data identitas jenis kelamin disinkronkan langsung dari NISN Dapodik',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.lock_outline,
                  color: AppColors.primaryGreen,
                  size: 20,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Text('Email Aktif Siswa *', style: AppTextStyles.subtitle2),
          const SizedBox(height: 8),
          TextField(
            controller: _registerEmailController,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              hintText: 'nama.siswa@smk.belajar.id atau email pribadi',
              hintStyle: AppTextStyles.bodyText1.copyWith(
                color: AppColors.textSecondary.withValues(alpha: 0.5),
              ),
              prefixIcon: const Icon(Icons.email_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.borderLight),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.borderLight),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Digunakan untuk konfirmasi token asesmen dan sertifikat digital UKK.',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 20),

          Text('Kata Sandi Baru *', style: AppTextStyles.subtitle2),
          const SizedBox(height: 8),
          TextField(
            controller: _registerPasswordController,
            obscureText: _obscureRegisterPassword,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Minimal 8 karakter kombinasi',
              hintStyle: AppTextStyles.bodyText1.copyWith(
                color: AppColors.textSecondary.withValues(alpha: 0.5),
              ),
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureRegisterPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () {
                  setState(() {
                    _obscureRegisterPassword = !_obscureRegisterPassword;
                  });
                },
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.borderLight),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.borderLight),
              ),
            ),
          ),
          const SizedBox(height: 20),

          Text('Konfirmasi Kata Sandi *', style: AppTextStyles.subtitle2),
          const SizedBox(height: 8),
          TextField(
            controller: _registerConfirmPasswordController,
            obscureText: _obscureRegisterConfirmPassword,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Ulangi kata sandi Anda',
              hintStyle: AppTextStyles.bodyText1.copyWith(
                color: AppColors.textSecondary.withValues(alpha: 0.5),
              ),
              prefixIcon: const Icon(Icons.lock_reset),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureRegisterConfirmPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () {
                  setState(() {
                    _obscureRegisterConfirmPassword =
                        !_obscureRegisterConfirmPassword;
                  });
                },
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.borderLight),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.borderLight),
              ),
            ),
          ),
          if (_registerConfirmPasswordController.text.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  _registerPasswordController.text ==
                          _registerConfirmPasswordController.text
                      ? Icons.check_circle
                      : Icons.cancel,
                  size: 14,
                  color:
                      _registerPasswordController.text ==
                          _registerConfirmPasswordController.text
                      ? AppColors.primaryGreen
                      : AppColors.errorRed,
                ),
                const SizedBox(width: 6),
                Text(
                  _registerPasswordController.text ==
                          _registerConfirmPasswordController.text
                      ? 'Konfirmasi kata sandi cocok'
                      : 'Kata sandi belum sama',
                  style: AppTextStyles.caption.copyWith(
                    color:
                        _registerPasswordController.text ==
                            _registerConfirmPasswordController.text
                        ? AppColors.primaryGreen
                        : AppColors.errorRed,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: _agreeTerms,
                  onChanged: (value) {
                    setState(() {
                      _agreeTerms = value ?? false;
                    });
                  },
                  activeColor: AppColors.primaryBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Saya menyetujui kepatuhan etika uji sertifikasi kompetensi kejuruan BNSP / LSP-P1 SMK serta mengizinkan integrasi verifikasi data Dapodik Kemendikbudristek.',
                  style: AppTextStyles.caption.copyWith(height: 1.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _handleRegister,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Daftar Sekarang sebagai Siswa',
                    style: AppTextStyles.buttonText,
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_forward,
                    color: Colors.white,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
          _buildGoogleButton(isLogin: false),
        ],
      ),
    );
  }

  Widget _buildRegisterFooter() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primaryBlue.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.assignment_ind_outlined,
                  color: AppColors.primaryBlue,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Anda Guru Pendamping?',
                      style: AppTextStyles.subtitle2,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Guru terdaftar resmi dengan NIP melalui Dapodik sekolah, tidak perlu mendaftar manual.',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _isLogin = true;
                        });
                      },
                      child: Text(
                        'Masuk dengan NIP di sini →',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Sudah memiliki akun? ', style: AppTextStyles.bodyText2),
            GestureDetector(
              onTap: () {
                setState(() {
                  _isLogin = true;
                });
              },
              child: Text(
                'Masuk Sekarang',
                style: AppTextStyles.bodyText2.copyWith(
                  color: AppColors.primaryBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.verified_user_outlined,
              color: AppColors.primaryGreen,
              size: 14,
            ),
            const SizedBox(width: 4),
            Text(
              'Sertifikasi Protokol Keamanan SSL 256-bit Terenkripsi',
              style: AppTextStyles.caption,
            ),
          ],
        ),
      ],
    );
  }
}
