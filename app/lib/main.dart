import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api/api_client.dart';
import 'app.dart';
import 'auth/ai_key_store.dart';
import 'auth/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 한글 글꼴을 먼저 다 불러온 뒤 화면을 그립니다.
  // 글꼴이 늦게 오면 첫 화면의 칩·버튼 너비가 잘못 계산되어 글자가 잘립니다(웹 실행에서 발생).
  await _loadFonts();

  // 로그인 준비 (Supabase 설정이 비어 있으면 건너뜀) · 이 기기 보안 저장소의 내 Gemini 키 (없으면 그대로)
  final auth = await createAuthService();
  final aiKey = AiKeyStore(SecureKeyVault());
  await aiKey.load();

  // 개인정보 동의 버전도 같은 보안 저장소에 둡니다 (docs/privacy.md)
  runApp(BadangApp(api: ApiClient(), auth: auth, aiKey: aiKey, consentVault: SecureKeyVault(name: 'badang-consent')));
}

Future<void> _loadFonts() async {
  final loader = FontLoader('Pretendard')
    ..addFont(rootBundle.load('assets/fonts/Pretendard-Regular.otf'))
    ..addFont(rootBundle.load('assets/fonts/Pretendard-Bold.otf'));
  await loader.load();
}
