import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:ukkmate/core/services/backend_config.dart';
import 'package:ukkmate/core/theme/app_colors.dart';
import 'package:ukkmate/core/theme/app_text_styles.dart';
import 'package:ukkmate/core/utils/date_formatter.dart';

class ChatBotScreen extends StatefulWidget {
  const ChatBotScreen({super.key});

  @override
  State<ChatBotScreen> createState() => _ChatBotScreenState();
}

class _ChatBotScreenState extends State<ChatBotScreen> {
  static const String _sessionsPrefKey = 'ukkmate_chat_sessions_v1';

  static const List<Map<String, String>> _modelOptions = [
    {'id': 'gemini-3.5-flash-lite', 'label': 'Gemini 3.5 Flash-Lite (Free)'},
    {'id': 'gemini-3-flash-preview', 'label': 'Gemini 3 Flash (Preview)'},
    {'id': 'gemini-3.5-flash', 'label': 'Gemini 3.5 Flash'},
    {'id': 'gemini-3.1-pro-preview', 'label': 'Gemini 3.1 Pro (Kuota Pro)'},
  ];

  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final SpeechToText _speech = SpeechToText();

  bool _isTyping = false;
  bool _isListening = false;
  String _selectedModel = 'gemini-3.5-flash-lite';
  String _thinkingLevel = 'medium'; // low | medium | high

  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _results = const [];
  List<Map<String, dynamic>> _tasks = const [];

  List<_ChatSession> _sessions = [];
  String _activeSessionId = '';
  final List<_PendingAttachment> _pendingAttachments = [];

  final List<String> _quickPrompts = [
    '📌 Kisi-kisi UKK RPL 2026',
    '💻 Query Database & SQL UKK',
    '⏱️ Tips Manajemen Waktu CBT',
    '📊 Bagaimana progres nilai dan jurusan saya?',
  ];

  @override
  void initState() {
    super.initState();
    _initSessions();
    _loadContextData();
  }

  _ChatSession _createNewSession({String? title}) {
    final now = DateTime.now().millisecondsSinceEpoch.toString();
    return _ChatSession(
      id: now,
      title: title ?? 'Obrolan Baru',
      messages: [
        _ChatMessage(
          text:
              'Halo! Saya **Miko**, asisten AI **UKKMate** (Gemini).\n'
              'Saya siap membantu Anda mempersiapkan Uji Kompetensi Keahlian (UKK) SMK, membaca foto/file soal, memahami materi RPL/TKJ, hingga mengecek progres belajar Anda.\n\n'
              'Ada yang bisa Miko bantu hari ini?',
          isUser: false,
          timestamp: DateFormatter.getCurrentTimeWib(),
        ),
      ],
    );
  }

  Future<void> _initSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionsPrefKey);
    List<_ChatSession> loaded = [];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List;
        loaded = decoded
            .map((e) => _ChatSession.fromMap(Map<String, dynamic>.from(e)))
            .toList();
      } catch (_) {}
    }
    if (loaded.isEmpty) {
      loaded = [_createNewSession(title: 'Persiapan UKK')];
    }
    if (!mounted) return;
    setState(() {
      _sessions = loaded;
      _activeSessionId = loaded.first.id;
    });
  }

  Future<void> _saveSessions() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _sessionsPrefKey,
      jsonEncode(_sessions.map((s) => s.toMap()).toList()),
    );
  }

  _ChatSession get _activeSession {
    if (_sessions.isEmpty) {
      final fallback = _createNewSession(title: 'Persiapan UKK');
      _sessions = [fallback];
      _activeSessionId = fallback.id;
      return fallback;
    }
    return _sessions.firstWhere(
      (s) => s.id == _activeSessionId,
      orElse: () => _sessions.first,
    );
  }

  Future<void> _loadContextData() async {
    Map<String, dynamic>? profile;
    List<Map<String, dynamic>> results = const [];
    List<Map<String, dynamic>> tasks = const [];
    try {
      profile = await BackendConfig().getCurrentProfile();
    } catch (_) {}
    try {
      results = await BackendConfig().fetchExamResults();
    } catch (_) {}
    try {
      tasks = await BackendConfig().fetchTasks();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _results = results;
      _tasks = tasks;
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _speech.stop();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _pickAttachment() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf', 'txt', 'csv'],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();

    final ext = (file.extension ?? '').toLowerCase();
    final mimeType = switch (ext) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'pdf' => 'application/pdf',
      'csv' => 'text/csv',
      _ => 'text/plain',
    };

    if (!mounted) return;
    setState(() {
      _pendingAttachments.add(
        _PendingAttachment(
          name: file.name,
          mimeType: mimeType,
          base64Data: base64Encode(bytes),
        ),
      );
    });
  }

  Future<void> _toggleVoiceInput() async {
    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if ((status == 'done' || status == 'notListening') && mounted) {
            setState(() => _isListening = false);
          }
        },
        onError: (_) {
          if (mounted) setState(() => _isListening = false);
        },
      );
      if (!available) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Izin mikrofon atau layanan suara tidak tersedia.'),
            backgroundColor: AppColors.warningOrange,
          ),
        );
        return;
      }
      setState(() => _isListening = true);
      await _speech.listen(
        listenOptions: SpeechListenOptions(partialResults: true),
        onResult: (res) {
          if (!mounted) return;
          setState(() {
            _textController.text = res.recognizedWords;
            _textController.selection = TextSelection.fromPosition(
              TextPosition(offset: _textController.text.length),
            );
          });
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isListening = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengaktifkan pesan suara: $e'),
          backgroundColor: AppColors.errorRed,
        ),
      );
    }
  }

  Future<void> _handleSubmitted(String text) async {
    final query = text.trim();
    if (query.isEmpty && _pendingAttachments.isEmpty) return;

    final session = _activeSession;
    final attachmentsCopy = List<_PendingAttachment>.from(_pendingAttachments);
    final attachmentLabel = attachmentsCopy.isEmpty
        ? ''
        : '\n📎 Lampiran: ${attachmentsCopy.map((a) => a.name).join(', ')}';
    final displayText =
        (query.isEmpty ? 'Analisis lampiran berikut:' : query) + attachmentLabel;

    _textController.clear();
    setState(() {
      _pendingAttachments.clear();
      if (session.title == 'Obrolan Baru' || session.title == 'Persiapan UKK') {
        if (query.isNotEmpty) {
          session.title = query.length > 28
              ? '${query.substring(0, 28)}...'
              : query;
        }
      }
      session.messages.add(
        _ChatMessage(
          text: displayText,
          isUser: true,
          timestamp: DateFormatter.getCurrentTimeWib(),
        ),
      );
      _isTyping = true;
    });
    await _saveSessions();
    _scrollToBottom();

    String reply;
    try {
      final nama = (_profile?['nama'] as String?)?.trim();
      final major = (_profile?['major'] as String?)?.trim();
      final scores = _results
          .map((r) => (r['score'] as num?)?.toDouble() ?? 0)
          .toList();
      final avg = scores.isEmpty
          ? 0.0
          : scores.reduce((a, b) => a + b) / scores.length;
      final pendingTasks = _tasks
          .where((t) => (t['status'] as String? ?? 'pending') != 'completed')
          .length;

      reply = await BackendConfig().sendGeminiChat(
        prompt: query.isEmpty ? 'Tolong analisis file/foto yang saya lampirkan.' : query,
        model: _selectedModel,
        thinkingLevel: _thinkingLevel,
        history: session.messages
            .take(session.messages.length - 1)
            .map((m) => {'text': m.text, 'isUser': m.isUser})
            .toList(),
        attachments: attachmentsCopy
            .map(
              (a) => {
                'name': a.name,
                'mimeType': a.mimeType,
                'base64Data': a.base64Data,
              },
            )
            .toList(),
        userContext: {
          if (nama != null && nama.isNotEmpty) 'nama': nama,
          if (major != null && major.isNotEmpty) 'jurusan': major,
          'rerata_cbt': avg.toStringAsFixed(1),
          'tugas_tertunda': pendingTasks,
        },
      );
    } catch (e) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      reply = _generateFallbackResponse(query, errorDetail: e.toString());
    }

    if (!mounted) return;
    setState(() {
      _isTyping = false;
      session.messages.add(
        _ChatMessage(
          text: reply,
          isUser: false,
          timestamp: DateFormatter.getCurrentTimeWib(),
        ),
      );
    });
    await _saveSessions();
    _scrollToBottom();
  }

  String _generateFallbackResponse(String query, {String? errorDetail}) {
    final q = query.toLowerCase();
    if (q.contains('progres') ||
        q.contains('nilai') ||
        q.contains('tugas') ||
        q.contains('rekomendasi') ||
        q.contains('jurusan')) {
      final nama = (_profile?['nama'] as String?)?.trim();
      final major = (_profile?['major'] as String?)?.trim();
      final pendingTasks = _tasks
          .where((t) => (t['status'] as String? ?? 'pending') != 'completed')
          .length;
      final scores = _results
          .map((r) => (r['score'] as num?)?.toDouble() ?? 0)
          .toList();
      final avg = scores.isEmpty
          ? 0.0
          : scores.reduce((a, b) => a + b) / scores.length;

      return '📊 **Ringkasan Progres Akun Anda${nama != null && nama.isNotEmpty ? ' ($nama)' : ''}**:\n\n'
          '• **Jurusan Terdaftar:** ${major != null && major.isNotEmpty ? major : 'Belum dipilih (atur di Profil)'}\n'
          '• **Rerata Nilai CBT:** ${avg.toStringAsFixed(1)}/100 (dari ${scores.length} sesi)\n'
          '• **Tugas Belum Selesai:** $pendingTasks tugas\n\n'
          '💡 *Saran*: ${avg < 75 ? 'Fokuskan latihan pada paket studi kasus hingga rerata minimal 75.' : 'Pertahankan konsistensi latihan dan periksa pembahasan soal untuk memantapkan persiapan UKK.'}';
    } else if (q.contains('kisi') || q.contains('rpl')) {
      return '📌 **Kisi-kisi Utama UKK RPL 2026 (Klaster Pemrograman Web & Basis Data)**:\n\n'
          '1. **Pemrograman Web**: Implementasi arsitektur MVC, CRUD berbasis database relasional, validasi form, dan otentikasi sesi.\n'
          '2. **Basis Data SQL**: Normalisasi tabel (1NF–3NF), pembuatan Relasi (Primary & Foreign Key), serta Query JOIN.\n'
          '3. **Keamanan & Pengujian**: Proteksi input terhadap SQL Injection serta pengujian fungsional (Black-box Testing).';
    } else if (q.contains('sql') || q.contains('query') || q.contains('database')) {
      return '💻 **Tips Query SQL untuk UKK**:\n\n'
          '• Gunakan `INNER JOIN` untuk menggabungkan data yang berelasi.\n'
          '• Gunakan fungsi agregasi (`COUNT`, `SUM`, `AVG`) bersama `GROUP BY` untuk laporan.\n'
          '• Selalu uji query di *pgAdmin/phpMyAdmin* sebelum memasukkannya ke aplikasi.';
    } else if (q.contains('waktu') || q.contains('cbt') || q.contains('tips')) {
      return '⏱️ **Strategi Sukses Menghadapi CBT UKKMate**:\n\n'
          '1. **Skim Soal Pertama Kali**: Jawab soal konseptual yang mudah terlebih dahulu.\n'
          '2. **Tandai Ragu-ragu**: Gunakan tombol ragu-ragu pada soal panjang lalu kembali di akhir.\n'
          '3. **Perhatikan Timer**: Sisakan 10 menit terakhir untuk memeriksa ulang seluruh jawaban.';
    }
    final cleanError = errorDetail?.trim();
    final isQuotaError =
        cleanError != null &&
        (cleanError.contains('429') ||
            cleanError.toLowerCase().contains('quota'));
    final diagnosticNote = (cleanError != null && cleanError.isNotEmpty)
        ? isQuotaError
              ? '\n\n⚠️ *Kuota model AI habis (429)*: Model Pro/Preview memiliki batas kuota ketat pada API key gratis. Coba ganti model di ikon pengaturan (kanan atas) ke **Gemini 3.5 Flash-Lite (Free)** atau tunggu beberapa saat.'
              : '\n\n⚠️ *Detail teknis*: `${cleanError.length > 180 ? '${cleanError.substring(0, 180)}...' : cleanError}`'
        : '';
    return 'Terima kasih atas pertanyaannya! 💡\n\n'
        'Saat ini AI berjalan pada mode offline/fallback (pastikan Edge Function `gemini-chat` sudah di-deploy dan secret `GEMINI_API_KEY` aktif di Supabase).'
        '$diagnosticNote\n\n'
        'Anda tetap dapat menanyakan ringkasan **progres nilai & jurusan**, **kisi-kisi UKK**, **SQL**, atau **strategi CBT**.';
  }

  Future<void> _showHistorySheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.adaptiveCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Riwayat Obrolan AI', style: AppTextStyles.headline3),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: () {
                        final newSession = _createNewSession();
                        setState(() {
                          _sessions.insert(0, newSession);
                          _activeSessionId = newSession.id;
                        });
                        _saveSessions();
                        Navigator.pop(ctx);
                      },
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Chat Baru'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _sessions.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      color: AppColors.adaptiveBorder(context),
                    ),
                    itemBuilder: (_, idx) {
                      final s = _sessions[idx];
                      final isActive = s.id == _activeSession.id;
                      return ListTile(
                        leading: Icon(
                          Icons.chat_bubble_outline,
                          color: isActive
                              ? AppColors.primaryBlue
                              : AppColors.adaptiveTextSecondary(context),
                        ),
                        title: Text(
                          s.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyText1.copyWith(
                            fontWeight: isActive
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          '${s.messages.length} pesan',
                          style: AppTextStyles.caption,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Ubah Nama',
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              onPressed: () async {
                                final ctrl = TextEditingController(
                                  text: s.title,
                                );
                                final newTitle = await showDialog<String>(
                                  context: context,
                                  builder: (dCtx) => AlertDialog(
                                    title: const Text('Ubah Nama Obrolan'),
                                    content: TextField(
                                      controller: ctrl,
                                      decoration: const InputDecoration(
                                        labelText: 'Nama Obrolan',
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(dCtx),
                                        child: const Text('Batal'),
                                      ),
                                      ElevatedButton(
                                        onPressed: () => Navigator.pop(
                                          dCtx,
                                          ctrl.text.trim(),
                                        ),
                                        child: const Text('Simpan'),
                                      ),
                                    ],
                                  ),
                                );
                                ctrl.dispose();
                                if (newTitle != null && newTitle.isNotEmpty) {
                                  setState(() => s.title = newTitle);
                                  setSheetState(() {});
                                  await _saveSessions();
                                }
                              },
                            ),
                            IconButton(
                              tooltip: 'Hapus Obrolan',
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 18,
                                color: AppColors.errorRed,
                              ),
                              onPressed: () async {
                                setState(() {
                                  _sessions.removeWhere((x) => x.id == s.id);
                                  if (_sessions.isEmpty) {
                                    final fresh = _createNewSession();
                                    _sessions.add(fresh);
                                    _activeSessionId = fresh.id;
                                  } else if (_activeSessionId == s.id) {
                                    _activeSessionId = _sessions.first.id;
                                  }
                                });
                                setSheetState(() {});
                                await _saveSessions();
                              },
                            ),
                          ],
                        ),
                        onTap: () {
                          setState(() => _activeSessionId = s.id);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showModelSettingsDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Pengaturan Model AI Gemini'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _selectedModel,
                decoration: const InputDecoration(labelText: 'Model AI'),
                items: [
                  for (final m in _modelOptions)
                    DropdownMenuItem(
                      value: m['id'],
                      child: Text(m['label']!),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _selectedModel = v);
                    setDialogState(() {});
                  }
                },
              ),
              const SizedBox(height: 14),
              Text(
                'Tingkat Penalaran (Thinking Mode)',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'low', label: Text('Low')),
                  ButtonSegment(value: 'medium', label: Text('Medium')),
                  ButtonSegment(value: 'high', label: Text('High')),
                ],
                selected: {_thinkingLevel},
                onSelectionChanged: (val) {
                  setState(() => _thinkingLevel = val.first);
                  setDialogState(() {});
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Selesai'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeMessages = _activeSession.messages;
    final modelLabel = _modelOptions.firstWhere(
      (m) => m['id'] == _selectedModel,
      orElse: () => _modelOptions.first,
    )['label']!;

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
        titleSpacing: 0,
        title: Row(
          children: [
            ClipOval(
              child: Image.asset(
                'assets/mascot_miko.jpg',
                width: 36,
                height: 36,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Miko • UKKMate AI',
                    style: AppTextStyles.subtitle1.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '$modelLabel • ${_thinkingLevel.toUpperCase()}',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.primaryGreen,
                      fontSize: 10,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Pilih Model & Mode AI',
            icon: Icon(
              Icons.tune,
              color: AppColors.adaptiveTextPrimary(context),
            ),
            onPressed: _showModelSettingsDialog,
          ),
          IconButton(
            tooltip: 'Riwayat Chat',
            icon: Icon(
              Icons.history,
              color: AppColors.adaptiveTextPrimary(context),
            ),
            onPressed: _showHistorySheet,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildQuickPrompts(),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              itemCount: activeMessages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == activeMessages.length) {
                  return _buildTypingIndicator();
                }
                return _buildChatBubble(activeMessages[index]);
              },
            ),
          ),
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildQuickPrompts() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        border: Border(
          bottom: BorderSide(
            color: AppColors.adaptiveBorder(context).withValues(alpha: 0.7),
          ),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: _quickPrompts.map((prompt) {
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                onTap: () => _handleSubmitted(prompt),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primaryBlue.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Text(
                    prompt,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.adaptiveCard(context),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.adaptiveBorder(context)),
            ),
            child: Text(
              'Gemini sedang mengetik...',
              style: AppTextStyles.caption.copyWith(
                fontStyle: FontStyle.italic,
                color: AppColors.adaptiveTextSecondary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(_ChatMessage message) {
    final avatarAsset = BackendConfig.defaultAvatarAsset(
      _profile?['jenis_kelamin'] as String?,
    );
    final avatarUrl = (_profile?['avatar_url'] as String?)?.trim();
    final ImageProvider<Object> userAvatar =
        (avatarUrl != null && avatarUrl.isNotEmpty)
        ? NetworkImage(avatarUrl)
        : AssetImage(avatarAsset);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: message.isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!message.isUser) ...[
            const CircleAvatar(
              radius: 16,
              backgroundImage: AssetImage('assets/mascot_miko.jpg'),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: message.isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: message.isUser
                        ? AppColors.primaryBlue
                        : AppColors.adaptiveCard(context),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(message.isUser ? 18 : 4),
                      bottomRight: Radius.circular(message.isUser ? 4 : 18),
                    ),
                    border: message.isUser
                        ? null
                        : Border.all(color: AppColors.adaptiveBorder(context)),
                  ),
                  child: _buildFormattedMessageText(
                    message.text,
                    AppTextStyles.bodyText1.copyWith(
                      color: message.isUser
                          ? Colors.white
                          : AppColors.adaptiveTextPrimary(context),
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      message.timestamp,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.adaptiveTextSecondary(context),
                        fontSize: 10,
                      ),
                    ),
                    if (!message.isUser) ...[
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: message.text));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Teks jawaban disalin ke clipboard'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                        child: Icon(
                          Icons.copy_rounded,
                          size: 12,
                          color: AppColors.adaptiveTextSecondary(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (message.isUser) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundImage: userAvatar,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFormattedMessageText(String rawText, TextStyle baseStyle) {
    final normalized = rawText
        .split('\n')
        .map((line) {
          final trimmed = line.trimLeft();
          if (trimmed.startsWith('* ') || trimmed.startsWith('- ')) {
            final indent = line.length - trimmed.length;
            return '${' ' * indent}• ${trimmed.substring(2)}';
          }
          return line;
        })
        .join('\n');

    final spans = <InlineSpan>[];
    final pattern = RegExp(r'\*\*(.+?)\*\*|`([^`]+)`');
    int lastEnd = 0;
    for (final match in pattern.allMatches(normalized)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: normalized.substring(lastEnd, match.start)));
      }
      if (match.group(1) != null) {
        spans.add(
          TextSpan(
            text: match.group(1),
            style: baseStyle.copyWith(fontWeight: FontWeight.bold),
          ),
        );
      } else if (match.group(2) != null) {
        spans.add(
          TextSpan(
            text: match.group(2),
            style: baseStyle.copyWith(fontFamily: 'monospace'),
          ),
        );
      }
      lastEnd = match.end;
    }
    if (lastEnd < normalized.length) {
      spans.add(TextSpan(text: normalized.substring(lastEnd)));
    }

    return SelectableText.rich(
      TextSpan(
        style: baseStyle,
        children: spans.isEmpty ? [TextSpan(text: normalized)] : spans,
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.adaptiveCard(context),
        border: Border(
          top: BorderSide(
            color: AppColors.adaptiveBorder(context).withValues(alpha: 0.8),
          ),
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_pendingAttachments.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: _pendingAttachments.map((att) {
                  return Chip(
                    label: Text(
                      att.name,
                      style: const TextStyle(fontSize: 11),
                    ),
                    onDeleted: () {
                      setState(() => _pendingAttachments.remove(att));
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 6),
            ],
            Row(
              children: [
                IconButton(
                  tooltip: 'Lampirkan Foto / PDF / File',
                  icon: Icon(
                    Icons.attach_file,
                    color: AppColors.adaptiveTextSecondary(context),
                  ),
                  onPressed: _pickAttachment,
                ),
                IconButton(
                  tooltip: _isListening
                      ? 'Hentikan Suara'
                      : 'Pesan Suara (Voice)',
                  icon: Icon(
                    _isListening ? Icons.mic : Icons.mic_none,
                    color: _isListening
                        ? AppColors.errorRed
                        : AppColors.adaptiveTextSecondary(context),
                  ),
                  onPressed: _toggleVoiceInput,
                ),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.adaptiveBg(context),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: AppColors.adaptiveBorder(context),
                      ),
                    ),
                    child: TextField(
                      controller: _textController,
                      style: TextStyle(
                        color: AppColors.adaptiveTextPrimary(context),
                      ),
                      onSubmitted: _handleSubmitted,
                      decoration: InputDecoration(
                        hintText: _isListening
                            ? 'Mendengarkan suara...'
                            : 'Tanyakan sesuatu tentang UKK...',
                        hintStyle: AppTextStyles.bodyText2.copyWith(
                          color: AppColors.adaptiveTextSecondary(context),
                        ),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: const BoxDecoration(
                    color: AppColors.primaryBlue,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    onPressed: () => _handleSubmitted(_textController.text),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingAttachment {
  final String name;
  final String mimeType;
  final String base64Data;

  const _PendingAttachment({
    required this.name,
    required this.mimeType,
    required this.base64Data,
  });
}

class _ChatSession {
  final String id;
  String title;
  final List<_ChatMessage> messages;

  _ChatSession({required this.id, required this.title, required this.messages});

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'messages': messages.map((m) => m.toMap()).toList(),
  };

  factory _ChatSession.fromMap(Map<String, dynamic> map) => _ChatSession(
    id: map['id']?.toString() ?? '',
    title: map['title']?.toString() ?? 'Obrolan',
    messages: (map['messages'] as List? ?? const [])
        .map((m) => _ChatMessage.fromMap(Map<String, dynamic>.from(m)))
        .toList(),
  );
}

class _ChatMessage {
  final String text;
  final bool isUser;
  final String timestamp;

  const _ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
    'text': text,
    'isUser': isUser,
    'timestamp': timestamp,
  };

  factory _ChatMessage.fromMap(Map<String, dynamic> map) => _ChatMessage(
    text: map['text']?.toString() ?? '',
    isUser: map['isUser'] == true,
    timestamp: map['timestamp']?.toString() ?? '',
  );
}
