import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/features/materi/embedded_media_stub.dart'
    if (dart.library.js_interop) 'package:ukkmate/features/materi/embedded_media_web.dart'
    as media_embed;

class MateriDetailScreen extends StatefulWidget {
  final Map<String, dynamic> material;
  final bool isBookmarked;
  final bool isCompleted;
  final VoidCallback onToggleBookmark;
  final VoidCallback onToggleComplete;

  const MateriDetailScreen({
    super.key,
    required this.material,
    required this.isBookmarked,
    required this.isCompleted,
    required this.onToggleBookmark,
    required this.onToggleComplete,
  });

  @override
  State<MateriDetailScreen> createState() => _MateriDetailScreenState();
}

class _MateriDetailScreenState extends State<MateriDetailScreen> {
  late bool _isBookmarked;
  late bool _isCompleted;
  String? _resolvedUrl;
  bool _isResolving = false;

  @override
  void initState() {
    super.initState();
    _isBookmarked = widget.isBookmarked;
    _isCompleted = widget.isCompleted;
    _resolveMediaUrl();
  }

  String get _rawLink => (widget.material['link'] as String? ?? '').trim();

  Future<void> _resolveMediaUrl() async {
    final link = _rawLink;
    if (link.isEmpty) return;
    final uri = Uri.tryParse(link);
    if (uri != null && uri.hasScheme) {
      setState(() => _resolvedUrl = link);
      return;
    }
    setState(() => _isResolving = true);
    try {
      final signedUrl = await BackendConfig().createStorageDownloadUrl(
        bucket: 'materials',
        path: link,
      );
      if (!mounted) return;
      setState(() {
        _resolvedUrl = signedUrl;
        _isResolving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isResolving = false);
    }
  }

  static String? _extractYouTubeId(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    final host = uri.host.toLowerCase();
    if (host.contains('youtu.be')) {
      return uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
    }
    if (host.contains('youtube.com')) {
      if (uri.pathSegments.contains('embed') && uri.pathSegments.length >= 2) {
        return uri.pathSegments[uri.pathSegments.indexOf('embed') + 1];
      }
      return uri.queryParameters['v'];
    }
    return null;
  }

  String _toEmbedUrl(String url) {
    final ytId = _extractYouTubeId(url);
    if (ytId != null && ytId.isNotEmpty) {
      return 'https://www.youtube.com/embed/$ytId?rel=0';
    }
    return url;
  }

  Future<void> _openUrl(String url, {required bool external}) async {
    try {
      final launched = await launchUrl(
        Uri.parse(url),
        mode: external
            ? LaunchMode.externalApplication
            : LaunchMode.inAppBrowserView,
      );
      if (!launched) {
        await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tautan tidak dapat dibuka: $error'),
          backgroundColor: AppColors.errorRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.material['title'] as String? ?? 'Detail Materi';
    final category = widget.material['category'] as String? ?? 'Umum';
    final content = widget.material['content'] as String? ?? '';
    final url = _resolvedUrl;
    final isYouTube = url != null && _extractYouTubeId(url) != null;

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
          'Detail Materi',
          style: AppTextStyles.subtitle1.copyWith(
            color: AppColors.adaptiveTextPrimary(context),
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: _isBookmarked ? 'Hapus dari Tersimpan' : 'Simpan Materi',
            icon: Icon(
              _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
              color: _isBookmarked
                  ? AppColors.primaryBlue
                  : AppColors.adaptiveTextSecondary(context),
            ),
            onPressed: () {
              setState(() => _isBookmarked = !_isBookmarked);
              widget.onToggleBookmark();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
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
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            category,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.primaryBlue,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (_isCompleted)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.successGreenBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Selesai',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.successGreenText,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      title,
                      style: AppTextStyles.headline3.copyWith(
                        fontSize: 18,
                        color: AppColors.adaptiveTextPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      content.isNotEmpty
                          ? content
                          : 'Ringkasan materi belum ditambahkan.',
                      style: AppTextStyles.bodyText2.copyWith(
                        color: AppColors.adaptiveTextSecondary(context),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Media Pembelajaran',
                style: AppTextStyles.headline3.copyWith(
                  fontSize: 15,
                  color: AppColors.adaptiveTextPrimary(context),
                ),
              ),
              const SizedBox(height: 10),
              if (_isResolving)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (url != null && url.isNotEmpty) ...[
                media_embed.buildEmbeddedMediaView(
                  context: context,
                  url: _toEmbedUrl(url),
                  viewId: '${widget.material['id'] ?? url}',
                  isYouTube: isYouTube,
                  onOpenInApp: () => _openUrl(url, external: false),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _openUrl(url, external: true),
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('Buka di Tab / Aplikasi Eksternal'),
                  ),
                ),
              ] else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.adaptiveCard(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.adaptiveBorder(context),
                    ),
                  ),
                  child: Text(
                    'Belum ada video, PDF, atau tautan pendukung pada materi ini.',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.adaptiveTextSecondary(context),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    setState(() => _isCompleted = !_isCompleted);
                    widget.onToggleComplete();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isCompleted
                        ? AppColors.primaryGreen
                        : AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(
                    _isCompleted
                        ? Icons.check_circle
                        : Icons.check_circle_outline,
                  ),
                  label: Text(
                    _isCompleted
                        ? 'Selesai Dipelajari (Ketuk untuk Batal)'
                        : 'Tandai Selesai Dipelajari',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
