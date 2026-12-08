import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../brand.dart';
import '../controllers/account_controller.dart';
import '../logic/account.dart';
import '../theme.dart';
import '../logic/keep_all.dart';

/// 계정 삭제(탈퇴) 화면 (웹 /account 와 같은 글).
/// 스토어 정책(구글 플레이 · 앱 스토어)상 앱 안에서 직접 탈퇴할 수 있어야 해서 만들었습니다.
/// 모든 화면 아래 링크와 바당 도우미의 로그아웃 옆 링크가 이 화면으로 옵니다.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AccountScreen()));

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late final AppScope _scope = AppScope.of(context);
  late final AccountController _c = AccountController(api: _scope.api, auth: _scope.auth, aiKey: _scope.aiKey, consent: _scope.consent);
  final _typed = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AccountText.pageTitle)),
      body: ListenableBuilder(
        listenable: Listenable.merge([_c, _scope.auth, _typed]),
        builder: (context, _) {
          final auth = _scope.auth;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(keepAll(AccountText.intro), style: const TextStyle(fontSize: 14, color: AppColors.muted)),
              const SizedBox(height: 12),
              if (_c.done)
                _Box(children: [
                  Row(children: [
                    Icon(Icons.check_circle, color: AppColors.primary, size: 20),
                    SizedBox(width: 6),
                    Text(keepAll(AccountText.doneTitle), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 8),
                  Text(keepAll(AccountText.doneBody), style: const TextStyle(fontSize: 14, color: AppColors.muted)),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text(AccountText.back)),
                ])
              else ...[
                _Box(children: [
                  for (final d in AccountText.deletes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(keepAll('• $d'), style: const TextStyle(fontSize: 14)),
                    ),
                  const SizedBox(height: 4),
                  Text(keepAll(AccountText.keeps), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                ]),
                const SizedBox(height: 12),
                if (!auth.loggedIn)
                  _Box(children: [
                    Text(keepAll(AccountText.loginTitle), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(keepAll(auth.configured ? AccountText.loginBody : AccountText.notConfigured),
                        style: const TextStyle(fontSize: 14, color: AppColors.muted)),
                    if (auth.configured) ...[
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: auth.signInWithGoogle,
                        icon: const Icon(Icons.login, size: 18),
                        label: const Text(AccountText.loginButton),
                      ),
                    ],
                  ])
                else
                  _Box(children: [
                    if (auth.email != null)
                      Text(keepAll(AccountText.signedInAs(auth.email!)), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Text(keepAll(AccountText.confirmLabel), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextField(controller: _typed, decoration: const InputDecoration(hintText: AccountText.confirmWord)),
                    if (_c.error != null) ...[
                      const SizedBox(height: 8),
                      Text(keepAll(_c.error!), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.secondary)),
                    ],
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      // 되돌릴 수 없는 일이라 바다색 버튼과 헷갈리지 않게 돌색
                      style: FilledButton.styleFrom(backgroundColor: AppColors.secondary),
                      onPressed: confirmMatches(_typed.text, AccountText.confirmWord) && !_c.busy ? _c.deleteAccount : null,
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: Text(_c.busy ? AccountText.busy : AccountText.button),
                    ),
                  ]),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// 흰 카드 상자 (테두리 · 모서리는 디자인 토큰)
class _Box extends StatelessWidget {
  const _Box({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}
