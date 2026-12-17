import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/core/widgets/user_avatar_badge.dart';
import 'package:ukkmate/features/chatbot/chatbot_screen.dart';

class BantuanScreen extends StatefulWidget {
  const BantuanScreen({super.key});

  @override
  State<BantuanScreen> createState() => _BantuanScreenState();
}

class _BantuanScreenState extends State<BantuanScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int? _expandedFaqIndex;

  static const List<Map<String, String>> _faqItems = [
    {
      'q': 'Bagaimana cara mereset password akun CBT?',
      'a':
          'Gunakan tombol "Lupa Kata Sandi?" di halaman Login untuk menerima tautan reset ke email terdaftar, atau hubungi Guru Pendamping UKK di sekolah Anda.',
    },
    {
      'q': 'Kenapa paket soal offline tidak bisa diakses?',
      'a':
          'Pastikan Anda pernah menyinkronkan Bank Soal saat online (klik tombol Sinkronkan Bank Soal di menu Latihan) agar paket soal tersimpan di cache lokal.',
    },
    {
      'q': 'Cara melihat rincian hasil penilaian uji kompetensi',
      'a':
          'Buka tab Riwayat di menu bawah untuk melihat skor tertinggi, rata-rata nilai, dan status proyeksi kelulusan sesuai standar LSP-P1 BNSP.',
    },
    {
      'q': 'Kendala koneksi putus saat sedang ujian berlangsung',
      'a':
          'UKKMate menyimpan jawaban secara lokal (Offline-First). Jika koneksi terputus saat submit, buka menu Status Sinkronisasi setelah jaringan pulih.',
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
              const SizedBox(height: 32),
              _buildWelcomeAndSearch(context),
              const SizedBox(height: 32),
              Text(
                'FAQ & Kendala Umum',
                style: AppTextStyles.headline3.copyWith(
                  fontSize: 16,
                  color: AppColors.adaptiveTextPrimary(context),
                ),
              ),
              const SizedBox(height: 16),
              _buildFaqList(context),
              const SizedBox(height: 32),
              Text(
                'Hubungi Kami',
                style: AppTextStyles.headline3.copyWith(
                  fontSize: 16,
                  color: AppColors.adaptiveTextPrimary(context),
                ),
              ),
              const SizedBox(height: 16),
              _buildContactOptions(context),
              const SizedBox(height: 24),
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
                Text('UKKMATE CBT', style: AppTextStyles.caption.copyWith(color: AppColors.primaryBlue, fontWeight: FontWeight.bold)),
                Text('Pusat Bantuan', style: AppTextStyles.headline3),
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
                  const Icon(Icons.circle, color: AppColors.successGreenText, size: 8),
                  const SizedBox(width: 6),
                  Text('Online', style: AppTextStyles.caption.copyWith(color: AppColors.successGreenText, fontWeight: FontWeight.bold)),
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

  Widget _buildWelcomeAndSearch(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Halo, ada yang bisa kami bantu?',
          style: AppTextStyles.headline1.copyWith(
            fontSize: 24,
            height: 1.2,
            color: AppColors.adaptiveTextPrimary(context),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.adaptiveCard(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.adaptiveBorder(context)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextField(
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
            style: TextStyle(
              color: AppColors.adaptiveTextPrimary(context),
              fontSize: 14,
            ),
            decoration: InputDecoration(
              icon: const Icon(Icons.search, color: AppColors.primaryBlue),
              hintText: 'Cari kendala (mis: lupa password)...',
              hintStyle: TextStyle(
                color: AppColors.adaptiveTextSecondary(context),
                fontSize: 14,
              ),
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFaqList(BuildContext context) {
    final filtered = _faqItems.where((item) {
      if (_searchQuery.isEmpty) return true;
      return item['q']!.toLowerCase().contains(_searchQuery) ||
          item['a']!.toLowerCase().contains(_searchQuery);
    }).toList();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: filtered.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Tidak ada FAQ yang cocok dengan pencarian Anda.',
                style: AppTextStyles.bodyText2.copyWith(
                  color: AppColors.adaptiveTextSecondary(context),
                ),
              ),
            )
          : Column(
              children: [
                for (int i = 0; i < filtered.length; i++) ...[
                  if (i > 0)
                    Divider(height: 1, color: AppColors.adaptiveBorder(context)),
                  _buildFaqItem(context, i, filtered[i]['q']!, filtered[i]['a']!),
                ],
              ],
            ),
    );
  }

  Widget _buildFaqItem(
    BuildContext context,
    int index,
    String question,
    String answer,
  ) {
    final isExpanded = _expandedFaqIndex == index;
    return InkWell(
      onTap: () => setState(() {
        _expandedFaqIndex = isExpanded ? null : index;
      }),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    question,
                    style: AppTextStyles.bodyText.copyWith(
                      fontWeight: FontWeight.w500,
                      color: AppColors.adaptiveTextPrimary(context),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Icon(
                  isExpanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: AppColors.adaptiveTextSecondary(context),
                ),
              ],
            ),
            if (isExpanded) ...[
              const SizedBox(height: 10),
              Text(
                answer,
                style: AppTextStyles.bodyText2.copyWith(
                  color: AppColors.adaptiveTextSecondary(context),
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildContactOptions(BuildContext context) {
    return Column(
      children: [
        _buildContactCard(
          context: context,
          icon: Icons.chat_bubble_outline,
          title: 'Chat Guru Pendamping',
          desc: 'Konsultasi UKK & tanya AI/Guru • 08.00 - 16.00 WIB',
          color: AppColors.primaryBlue,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChatBotScreen()),
            );
          },
        ),
        const SizedBox(height: 16),
        _buildContactCard(
          context: context,
          icon: Icons.email_outlined,
          title: 'Email Dukungan',
          desc: 'Balasan maks. 1x24 jam kerja',
          color: AppColors.primaryGreen,
          onTap: () async {
            final uri = Uri(
              scheme: 'mailto',
              path: 'dukungan@ukkmate.sch.id',
              queryParameters: {'subject': 'Bantuan Aplikasi UKKMate'},
            );
            final launched = await launchUrl(uri);
            if (!launched && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Hubungi email dukungan: dukungan@ukkmate.sch.id'),
                ),
              );
            }
          },
        ),
      ],
    );
  }

  Widget _buildContactCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String desc,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.adaptiveCard(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.adaptiveBorder(context)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.headline3.copyWith(
                      fontSize: 16,
                      color: AppColors.adaptiveTextPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    desc,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.adaptiveTextSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: AppColors.adaptiveTextSecondary(context).withValues(alpha: 0.6),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
