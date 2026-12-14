import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../core/config/app_config.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/app_chrome.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];

  bool _isLoading = false;

  static const List<String> _starterPrompts = [
    'Bagaimana cara menentukan harga jual pizza?',
    'Apa bedanya biaya tetap dan biaya variabel?',
    'Tips promosi jajanan sekolah agar laris',
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage([String? presetText]) async {
    if (_isLoading) return;
    final text = (presetText ?? _controller.text).trim();
    if (text.isEmpty) return;

    if (presetText == null) {
      _controller.clear();
    }

    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true));
      _isLoading = true;
    });
    _scrollToBottom();

    final reply = await _fetchReply(text);
    if (!mounted) return;

    setState(() {
      _messages.add(_ChatMessage(text: reply, isUser: false));
      _isLoading = false;
    });
    _scrollToBottom();
  }

  Future<String> _fetchReply(String userText) async {
    if (AppConfig.openRouterApiKey.isEmpty) {
      return _localFallbackReply(userText);
    }

    try {
      final history = _messages
          .take(10)
          .map(
            (m) => {
              'role': m.isUser ? 'user' : 'assistant',
              'content': m.text,
            },
          )
          .toList();

      final response = await http
          .post(
            Uri.parse('https://openrouter.ai/api/v1/chat/completions'),
            headers: {
              'Authorization': 'Bearer ${AppConfig.openRouterApiKey}',
              'Content-Type': 'application/json',
              'X-Title': 'PizzaJoss Edukasi',
            },
            body: jsonEncode({
              'model': 'deepseek/deepseek-r1:free',
              'messages': [
                {
                  'role': 'system',
                  'content':
                      'Kamu adalah asisten belajar kewirausahaan SMP bernama Asisten PizzaJoss. Jawab dengan bahasa Indonesia yang ramah, ringkas, jelas, dan mudah dipahami siswa.',
                },
                ...history,
              ],
            }),
          )
          .timeout(AppConfig.chatTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final choices = data is Map<String, dynamic> ? data['choices'] : null;
        if (choices is List && choices.isNotEmpty) {
          final first = choices.first;
          final msg = first is Map<String, dynamic> ? first['message'] : null;
          final content = msg is Map<String, dynamic> ? msg['content'] : null;
          if (content is String && content.trim().isNotEmpty) {
            return content.trim();
          }
        }
      }
      return _localFallbackReply(userText);
    } catch (_) {
      return _localFallbackReply(userText);
    }
  }

  String _localFallbackReply(String query) {
    final lower = query.toLowerCase();
    if (lower.contains('harga') || lower.contains('modal') || lower.contains('laba')) {
      return 'Cara menentukan harga jual: hitung total biaya bahan dan kemasan per porsi (HPP), lalu tambahkan margin keuntungan yang wajar (misalnya 25% hingga 40%). Pastikan harganya tetap sesuai daya beli teman sekolah.';
    }
    if (lower.contains('biaya tetap') || lower.contains('variabel')) {
      return 'Biaya tetap adalah pengeluaran yang nilainya stabil tiap bulan, seperti sewa tempat atau penyusutan alat. Biaya variabel berubah mengikuti jumlah pesanan, seperti tepung, keju, sosis, dan kotak kemasan.';
    }
    if (lower.contains('promosi') || lower.contains('laris') || lower.contains('jual')) {
      return 'Tips promosi efektif: buat foto produk yang cerah dan rapi, cantumkan harga dengan jelas, tawarkan paket hemat bersama teman, dan jaga rasa serta kebersihan agar pelanggan merekomendasikan produkmu.';
    }
    return 'Dalam berwirausaha, mulailah dari mengamati kebutuhan sekitar, hitung modal secara rapi, jaga kualitas produk, dan catat setiap pemasukan serta pengeluaran harian.';
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return SunnyPageScaffold(
      title: 'TANYA WIRAUSAHA',
      showBack: true,
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _buildEmptyState()
                : ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: _messages.length + (_isLoading ? 1 : 0),
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      if (index == _messages.length) {
                        return const _TypingBubble();
                      }
                      return _MessageBubble(message: _messages[index]);
                    },
                  ),
          ),
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.smart_toy_rounded,
                size: 38,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Asisten Belajar PizzaJoss',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tanyakan seputar modal, harga jual, atau strategi promosi usaha.',
              textAlign: TextAlign.center,
              style: AppTextStyles.cardSubtitle(),
            ),
            const SizedBox(height: 18),
            ..._starterPrompts.map(
              (prompt) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => _sendMessage(prompt),
                    style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      backgroundColor: AppColors.card,
                      foregroundColor: AppColors.ink,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      prompt,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              maxLines: 3,
              minLines: 1,
              maxLength: 400,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(),
              decoration: const InputDecoration(
                hintText: 'Tulis pertanyaanmu di sini...',
                counterText: '',
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 48,
            height: 48,
            child: ElevatedButton(
              onPressed: _isLoading ? null : () => _sendMessage(),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.zero,
                shape: const CircleBorder(),
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.ink,
              ),
              child: const Icon(Icons.send_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({required this.text, required this.isUser});

  final String text;
  final bool isUser;
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final _ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: isUser ? AppColors.primary : AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: isUser ? null : Border.all(color: AppColors.border),
          ),
          child: SelectableText(
            message.text,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              height: 1.45,
              fontWeight: FontWeight.w500,
              color: AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          'Sedang mengetik...',
          style: AppTextStyles.cardSubtitle(),
        ),
      ),
    );
  }
}
