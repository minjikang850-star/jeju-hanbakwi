import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../auth/ai_key_store.dart';
import '../auth/auth_service.dart';
import '../brand.dart';
import 'consent_controller.dart';
import 'safe_notifier.dart';

/// 계정 삭제(탈퇴): 서버 DELETE /me → 이 기기의 동의 기록 · 내 Gemini 키 지우기 → 로그아웃.
/// (웹 hooks/useDeleteAccount.ts 와 같은 흐름) 로그아웃해도 [done] 은 남아 화면이 완료 안내를 보여 줍니다.
class AccountController extends ChangeNotifier with SafeNotifier {
  AccountController({required this.api, required this.auth, required this.aiKey, required this.consent});

  final ApiClient api;
  final AuthService auth;
  final AiKeyStore aiKey;
  final ConsentController consent;

  bool busy = false;
  bool done = false;
  String? error;

  Future<void> deleteAccount() async {
    final token = auth.accessToken;
    if (token == null || busy) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await api.deleteAccount(token);
    } on ApiException {
      busy = false;
      error = AccountText.error;
      notifyListeners();
      return;
    }
    await consent.forget();
    await aiKey.clear();
    busy = false;
    done = true;
    notifyListeners();
    try {
      await auth.signOut();
    } catch (_) {
      // 계정은 이미 지워졌으므로 로그아웃 실패는 넘깁니다. (AuthService 가 이 기기 로그인 정보는 지움)
    }
  }
}
