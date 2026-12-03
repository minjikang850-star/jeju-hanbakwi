import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../app_scope.dart';
import '../brand.dart';
import '../controllers/chat_controller.dart';
import '../logic/chat.dart';
import '../models/chat.dart';
import '../theme.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/state_views.dart';
import 'place_detail_screen.dart';

/// 바당 도우미 챗봇 (웹의 /chat). 서버 POST /coast/chat(Gemini)에 묻고, 답에 나온 장소는 상세 화면으로 이어 줍니다.
/// 위는 대화(스크롤), 아래는 입력칸(늘 보임).
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final ChatController _c = ChatController(api: AppScope.of(context).api);
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {})); // 보내기 버튼 켜기·끄기, 글자 수 안내
    _c.addListener(_scrollToEnd);
  }

  @override
  void dispose() {
    _c.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // 새 말풍선이 생기면 맨 아래가 보이게 내립니다. (그린 뒤에 길이가 정해져서 다음 프레임에)
  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  void _send([String? text]) {
    if (_c.send(text ?? _input.text) && text == null) _input.clear();
  }

  Future<void> _openPlace(ChatPlace chatPlace) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final found = await _c.placeFor(chatPlace.id);
      if (!mounted || found == null) return;
      await PlaceDetailScreen.open(context, place: found.place, all: found.all);
    } on ApiException {
      messenger?.showSnackBar(const SnackBar(content: Text(ChatText.placeError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: _c,
        builder: (context, _) {
          final lastId = _c.messages.isEmpty ? null : _c.messages.last.id;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.all(16),
                  children: [
                    CenteredBody(
                      maxWidth: 760,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Header(showReset: _c.messages.isNotEmpty, onReset: _c.reset),
                          const SizedBox(height: 16),
                          if (_c.messages.isEmpty) _Examples(onPick: _send),
                          for (final m in _c.messages) ...[
                            ChatBubble(message: m, onRetry: _c.retry, canRetry: m.id == lastId && !_c.sending, onPlace: _openPlace),
                            const SizedBox(height: 10),
                          ],
                          if (_c.sending)
                            const Row(
                              children: [
                                SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                                SizedBox(width: 8),
                                Flexible(child: Text(ChatText.sending, style: TextStyle(color: AppColors.muted))),
                              ],
                            ),
                          const SizedBox(height: 12),
                          const Text(ChatText.notice, style: TextStyle(fontSize: 12, color: AppColors.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _InputBar(controller: _input, sending: _c.sending, onSend: () => _send()),
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.showReset, required this.onReset});
  final bool showReset;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(ChatText.eyebrow, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.secondary)),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(child: Text(ChatText.title, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800))),
            if (showReset) TextButton.icon(onPressed: onReset, icon: const Icon(Icons.refresh, size: 18), label: const Text(ChatText.reset)),
          ],
        ),
        const SizedBox(height: 4),
        const Text(ChatText.subtitle, style: TextStyle(color: AppColors.muted)),
      ],
    );
  }
}

/// 대화가 비어 있을 때: 챗봇이 하는 일마다 예시 질문. 누르면 바로 보냅니다.
class _Examples extends StatelessWidget {
  const _Examples({required this.onPick});
  final void Function(String text) onPick;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(ChatText.examplesLabel, style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final q in ChatText.examples) ActionChip(label: Text(q), onPressed: () => onPick(q))],
        ),
        const SizedBox(height: 8),
        const Text(ChatText.followUpHint, style: TextStyle(fontSize: 12, color: AppColors.muted)),
      ],
    );
  }
}

/// 아래에 붙은 입력칸 + 보내기 버튼. 500자를 넘으면 안내하고 버튼을 끕니다.
class _InputBar extends StatelessWidget {
  const _InputBar({required this.controller, required this.sending, required this.onSend});
  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final text = controller.text.trim();
    final tooLong = text.length > maxMessage;
    final canSend = !sending && text.isNotEmpty && !tooLong;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: const BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.line))),
      child: CenteredBody(
        maxWidth: 760,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => canSend ? onSend() : null,
                    decoration: const InputDecoration(hintText: ChatText.placeholder, isDense: true),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(onPressed: canSend ? onSend : null, icon: const Icon(Icons.send), tooltip: ChatText.send),
              ],
            ),
            if (tooLong)
              const Padding(
                padding: EdgeInsets.only(top: 4, left: 4),
                child: Text(ChatText.tooLong, style: TextStyle(fontSize: 12, color: AppColors.secondary)),
              ),
          ],
        ),
      ),
    );
  }
}
