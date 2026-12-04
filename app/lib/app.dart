import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'app_scope.dart';
import 'auth/ai_key_store.dart';
import 'auth/auth_service.dart';
import 'brand.dart';
import 'controllers/consent_controller.dart';
import 'controllers/saved_places_controller.dart';
import 'screens/home_shell.dart';
import 'theme.dart';
import 'widgets/consent_dialog.dart';

/// 앱의 뿌리. api · 로그인 · 내 키를 밖에서 받으므로 테스트에서 가짜를 넣을 수 있습니다.
/// auth · aiKey 를 주지 않으면 로그인이 꺼진 상태 · 메모리에만 두는 키로 켜집니다.
/// consentVault 는 개인정보 동의 버전을 두는 곳 (주지 않으면 메모리 — 앱을 켤 때마다 다시 물음).
class BadangApp extends StatefulWidget {
  const BadangApp({super.key, required this.api, this.auth, this.aiKey, this.consentVault});
  final ApiClient api;
  final AuthService? auth;
  final AiKeyStore? aiKey;
  final KeyVault? consentVault;

  @override
  State<BadangApp> createState() => _BadangAppState();
}

class _BadangAppState extends State<BadangApp> {
  late final ShellController _shell = ShellController();
  late final AuthService _auth = widget.auth ?? AuthService.disabled();
  late final AiKeyStore _aiKey = widget.aiKey ?? AiKeyStore(MemoryKeyVault());
  late final SavedPlacesController _saved = SavedPlacesController(api: widget.api, auth: _auth);
  late final ConsentController _consent = ConsentController(api: widget.api, auth: _auth, vault: widget.consentVault ?? MemoryKeyVault());
  // 동의 창은 로그인 버튼이 있는 어느 화면에서든 떠야 해서, 맨 위 Navigator 로 띄웁니다.
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _consent.ask = (mode, error) async {
      final context = _navigatorKey.currentContext;
      if (context == null) return false;
      return showConsentDialog(context, mode, error);
    };
    _consent.start();
  }

  @override
  void dispose() {
    _consent.dispose();
    _shell.dispose();
    _saved.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      api: widget.api,
      shell: _shell,
      auth: _auth,
      aiKey: _aiKey,
      saved: _saved,
      consent: _consent,
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        title: Brand.name,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        // 웹에서 마우스로도 가로 줄(해시태그 · 카드)을 끌어 넘길 수 있게 합니다. (기본은 손가락·펜만)
        scrollBehavior: const MaterialScrollBehavior().copyWith(dragDevices: PointerDeviceKind.values.toSet()),
        home: const HomeShell(),
      ),
    );
  }
}
