import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../auth/ai_key_store.dart';
import '../brand.dart';
import '../theme.dart';
import '../logic/keep_all.dart';

/// 바당 도우미의 "내 Gemini 키" 칸 (웹의 components/ChatKeySettings.tsx).
/// 키는 이 기기 보안 저장소에만 두고(AiKeyStore), 저장한 키는 다시 그리지 않고 앞뒤 4자만 보여 줍니다.
class ChatKeyPanel extends StatefulWidget {
  const ChatKeyPanel({super.key, required this.aiKey, required this.api, required this.token});

  final AiKeyStore aiKey;
  final ApiClient api;
  final String? token; // 키 확인은 로그인한 사람만

  @override
  State<ChatKeyPanel> createState() => _ChatKeyPanelState();
}

class _ChatKeyPanelState extends State<ChatKeyPanel> {
  final _draft = TextEditingController();
  String? _error;
  bool _savedNow = false;
  bool _checking = false;
  ({bool ok, String message})? _check;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final error = await widget.aiKey.save(_draft.text);
    if (!mounted) return;
    setState(() {
      _error = error;
      _savedNow = error == null;
      _check = null;
      if (error == null) _draft.clear(); // 저장한 키는 입력칸에 남기지 않습니다
    });
  }

  Future<void> _runCheck() async {
    final key = widget.aiKey.key;
    final token = widget.token;
    if (key == null || token == null) return;
    setState(() => _checking = true);
    ({bool ok, String message}) result;
    try {
      final r = await widget.api.checkAiKey(token, key);
      result = (ok: r.ok, message: r.message);
    } on ApiException catch (e) {
      result = (ok: false, message: e.message.isEmpty ? ChatText.keyCheckFailed : e.message);
    }
    if (!mounted) return;
    setState(() {
      _checking = false;
      _check = result;
    });
  }

  Future<void> _clear() async {
    await widget.aiKey.clear();
    if (!mounted) return;
    setState(() {
      _savedNow = false;
      _check = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.aiKey,
      builder: (context, _) {
        final masked = widget.aiKey.masked;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.key, size: 18, color: AppColors.primary),
                  SizedBox(width: 6),
                  Text(ChatText.keyTitle, style: TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 6),
              Text(keepAll(ChatText.keyBody), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              Text(keepAll(ChatText.keyPrivacy), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.sand, borderRadius: BorderRadius.circular(AppRadius.card)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.shield_outlined, size: 18, color: AppColors.primary),
                    SizedBox(width: 6),
                    Expanded(child: Text(keepAll(ChatText.keyShared), style: TextStyle(fontSize: 13))),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (masked != null) ...[
                Text(keepAll(ChatText.keySaved(masked)), style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _checking || widget.token == null ? null : _runCheck,
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: Text(_checking ? ChatText.keyChecking : ChatText.keyCheck),
                    ),
                    OutlinedButton.icon(
                      onPressed: _clear,
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text(ChatText.keyClear),
                    ),
                  ],
                ),
                if (_savedNow && _check == null)
                  Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(keepAll(ChatText.keySavedNow), style: TextStyle(fontSize: 13, color: AppColors.secondary)),
                  ),
                if (_check != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      keepAll(_check!.message),
                      style: TextStyle(fontSize: 13, color: _check!.ok ? AppColors.secondary : AppColors.primary),
                    ),
                  ),
              ] else ...[
                // 글자가 보이지 않게 가리고, 키보드가 기억·추천하지 않게 합니다.
                TextField(
                  controller: _draft,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: const InputDecoration(labelText: ChatText.keyLabel, hintText: 'AIza...', isDense: true),
                  onSubmitted: (_) => _save(),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(keepAll(_error!), style: const TextStyle(fontSize: 13, color: AppColors.primary)),
                  ),
                const SizedBox(height: 8),
                ListenableBuilder(
                  listenable: _draft,
                  builder: (context, _) => FilledButton(
                    onPressed: _draft.text.trim().isEmpty ? null : _save,
                    child: const Text(ChatText.keySave),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
