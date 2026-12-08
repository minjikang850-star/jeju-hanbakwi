import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../app_scope.dart';
import '../brand.dart';
import '../controllers/chat_controller.dart';
import '../logic/chat.dart';
import '../models/chat.dart';
import '../theme.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/chat_key_panel.dart';
import '../widgets/state_views.dart';
import 'account_screen.dart';
import 'place_detail_screen.dart';
import '../logic/keep_all.dart';

/// 바당 도우미 챗봇 (웹의 /chat). 서버 POST /coast/chat(Gemini)에 묻고, 답에 나온 장소는 상세 화면으로 이어 줍니다.
/// 위는 대화(스크롤), 아래는 입력칸(늘 보임). 로그인해야 물을 수 있고(계정마다 무료 3번), 그 뒤엔 내 Gemini 키로 계속 씁니다.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final AppScope _scope = AppScope.of(context);
  late final ChatController _c = ChatController(api: _scope.api, auth: _scope.auth, aiKey: _scope.aiKey);
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {})); // 보내기 버튼 켜기·끄기, 글자 수 안내
    _c.addListener(_scrollToEnd);
    _scope.auth.addListener(_c.loadQuota); // 로그인 · 로그아웃 · 계정이 바뀌면 남은 횟수를 다시
    _c.loadQuota();
  }

  @override
  void dispose() {
    _scope.auth.removeListener(_c.loadQuota);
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
      messenger?.showSnackBar(SnackBar(content: Text(keepAll(ChatText.placeError))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge([_c, _scope.auth, _scope.aiKey]),
        builder: (context, _) {
          final auth = _scope.auth;
          final lastId = _c.messages.isEmpty ? null : _c.messages.last.id;
          final quota = _c.quota;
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
                          if (auth.loggedIn && auth.email != null) _Account(email: auth.email!, onSignOut: auth.signOut),
                          const SizedBox(height: 16),
                          if (!auth.loggedIn) _LoginCard(configured: auth.configured, onSignIn: auth.signInWithGoogle),
                          if (auth.loggedIn && _c.messages.isEmpty) _Examples(onPick: _send),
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
                          if (auth.loggedIn) ...[
                            const SizedBox(height: 4),
                            // 내 키 칸: 키가 있거나 무료를 다 썼거나 키 때문에 실패했으면 펼쳐 둠
                            if (_c.needKey)
                              ChatKeyPanel(aiKey: _scope.aiKey, api: _scope.api, token: auth.accessToken)
                            else
                              ExpansionTile(
                                title: const Text(ChatText.keyTitle, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                                tilePadding: EdgeInsets.zero,
                                childrenPadding: const EdgeInsets.only(bottom: 8),
                                children: [ChatKeyPanel(aiKey: _scope.aiKey, api: _scope.api, token: auth.accessToken)],
                              ),
                          ],
                          const SizedBox(height: 12),
                          Text(keepAll(ChatText.notice), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (auth.loggedIn)
                _InputBar(
                  controller: _input,
                  sending: _c.sending,
                  onSend: () => _send(),
                  quotaText: quota == null ? null : quotaLine(quota, usingOwnKey: _scope.aiKey.hasKey),
                ),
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
            Expanded(child: Text(keepAll(ChatText.title), style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800))),
            if (showReset) TextButton.icon(onPressed: onReset, icon: const Icon(Icons.refresh, size: 18), label: const Text(ChatText.reset)),
          ],
        ),
        const SizedBox(height: 4),
        Text(keepAll(ChatText.subtitle), style: const TextStyle(color: AppColors.muted)),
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
        Text(keepAll(ChatText.followUpHint), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
      ],
    );
  }
}

/// 아래에 붙은 입력칸 + 보내기 버튼. 500자를 넘으면 안내하고 버튼을 끕니다.
class _InputBar extends StatelessWidget {
  const _InputBar({required this.controller, required this.sending, required this.onSend, this.quotaText});
  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;
  final String? quotaText; // "무료 2번 남았어요 · 오늘 1/30번" (못 받았으면 null)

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
            if (quotaText != null)
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 4),
                child: Text(keepAll(quotaText!), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ),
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
              Padding(
                padding: EdgeInsets.only(top: 4, left: 4),
                child: Text(keepAll(ChatText.tooLong), style: TextStyle(fontSize: 12, color: AppColors.secondary)),
              ),
          ],
        ),
      ),
    );
  }
}

/// 로그인한 계정 한 줄 + 로그아웃
class _Account extends StatelessWidget {
  const _Account({required this.email, required this.onSignOut});
  final String email;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        children: [
          Text(keepAll(ChatText.signedInAs(email)), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          TextButton.icon(
            onPressed: onSignOut,
            icon: const Icon(Icons.logout, size: 14),
            label: const Text(ChatText.signOut, style: TextStyle(fontSize: 12)),
          ),
          TextButton(
            onPressed: () => AccountScreen.open(context),
            child: const Text(AccountText.link, style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

/// 로그인 전: 왜 로그인하는지 + 하는 일 + 구글 로그인 단추 (설정이 없으면 안내만)
class _LoginCard extends StatelessWidget {
  const _LoginCard({required this.configured, required this.onSignIn});
  final bool configured;
  final Future<void> Function() onSignIn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(ChatText.loginTitle, style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(keepAll(ChatText.loginBody), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 8),
          for (final q in ChatText.examples) Text(keepAll('· $q'), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 12),
          if (configured)
            FilledButton.icon(onPressed: onSignIn, icon: const Icon(Icons.login), label: const Text(ChatText.loginButton))
          else
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.sand, borderRadius: BorderRadius.circular(AppRadius.card)),
              child: Text(keepAll(ChatText.loginNotConfigured), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
            ),
        ],
      ),
    );
  }
}
