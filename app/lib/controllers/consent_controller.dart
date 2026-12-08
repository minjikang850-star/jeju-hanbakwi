import '../api/api_client.dart';
import '../auth/ai_key_store.dart';
import '../auth/auth_service.dart';
import '../brand.dart';
import '../logic/consent.dart';

/// 동의 창의 모양: before = 로그인 전(취소하면 로그인 안 함) / after = 로그인했는데 동의 기록이 없음(거부하면 로그아웃)
enum ConsentMode { before, after }

/// 동의 창을 띄우고 "동의했는지" 를 돌려주는 함수. 화면(app.dart)이 넣어 줍니다. error 는 창에 보여 줄 오류.
typedef ConsentAsk = Future<bool> Function(ConsentMode mode, String? error);

/// 구글 로그인(가입) 앞뒤의 개인정보 동의 절차 (docs/privacy.md, 웹 hooks/useConsentGate.ts 와 같은 흐름).
///  - 로그인 전: 이 기기에 지금 버전 동의가 없으면 동의 창 → 동의하면 기기에 저장하고 로그인
///  - 로그인 뒤: 서버 기록을 보고, 기기에서 동의했으면 서버에 남기고, 어디에도 없으면 동의 창을 다시 (거부하면 로그아웃)
/// 화면들은 auth.signInWithGoogle 만 부르면 됩니다. (AuthService.beforeSignIn 으로 이 클래스가 끼어듦)
class ConsentController {
  ConsentController({required this.api, required this.auth, required KeyVault vault}) : _vault = vault;

  final ApiClient api;
  final AuthService auth;
  final KeyVault _vault; // 이 기기에 "몇 버전에 동의했는지" 를 두는 곳 (값은 버전 날짜뿐)

  ConsentAsk? ask;
  String? _localVersion;
  String? _checkedUser; // 서버 기록을 이미 확인한 사람 (토큰은 한 시간마다 바뀌어서 사람 기준으로 한 번만)

  /// 앱을 켤 때 한 번: 기기 저장값을 읽고, 로그인 전후를 지켜봅니다.
  Future<void> start() async {
    try {
      _localVersion = await _vault.read();
    } catch (_) {
      _localVersion = null; // 저장소를 못 쓰면 "동의 없음" 으로 보고 다시 묻습니다.
    }
    auth.beforeSignIn = beforeSignIn;
    auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  void dispose() => auth.removeListener(_onAuthChanged);

  /// 로그인 버튼을 누르면 불립니다. false 면 로그인하지 않습니다.
  Future<bool> beforeSignIn() async {
    if (!needsConsentBeforeLogin(_localVersion, PrivacyText.version)) return true;
    final agreed = await ask?.call(ConsentMode.before, null) ?? false;
    if (agreed) await _saveLocal();
    return agreed; // 로그인 뒤 _onAuthChanged 가 서버에 기록을 남깁니다.
  }

  void _onAuthChanged() {
    final user = auth.userId;
    if (user == null) {
      _checkedUser = null;
      return;
    }
    if (user == _checkedUser) return;
    _checkedUser = user;
    _checkServer();
  }

  /// 서버가 꺼져 있으면 넘어가고, 다음에 앱을 켤 때 다시 봅니다.
  Future<void> _checkServer() async {
    final token = auth.accessToken;
    if (token == null) return;
    try {
      final server = await api.getConsent(token);
      switch (afterLoginStep(server, _localVersion)) {
        case AfterLoginStep.done:
          return;
        case AfterLoginStep.send:
          await api.putConsent(token, server.current);
        case AfterLoginStep.ask:
          await _askAfterLogin();
      }
    } on ApiException {
      return;
    }
  }

  /// 로그인했는데 동의 기록이 없을 때. 저장에 실패하면 오류를 보여 주며 다시 묻고, 거부하면 로그아웃합니다.
  Future<void> _askAfterLogin() async {
    String? error;
    while (true) {
      final agreed = await ask?.call(ConsentMode.after, error) ?? false;
      if (!agreed) {
        await auth.signOut();
        return;
      }
      await _saveLocal();
      final token = auth.accessToken;
      if (token == null) return;
      try {
        await api.putConsent(token, PrivacyText.version);
        return;
      } on ApiException catch (e) {
        error = e.code == 'old_version' ? e.message : PrivacyText.saveError;
      }
    }
  }

  /// 탈퇴한 뒤: 이 기기의 동의 기록을 지워, 다시 가입할 때 동의부터 다시 받습니다.
  Future<void> forget() async {
    _localVersion = null;
    _checkedUser = null;
    try {
      await _vault.delete();
    } catch (_) {
      // 저장소를 쓸 수 없으면 지울 것도 없습니다.
    }
  }

  Future<void> _saveLocal() async {
    _localVersion = PrivacyText.version;
    try {
      await _vault.write(PrivacyText.version);
    } catch (_) {
      // 저장하지 못해도 이번 로그인은 진행합니다. (서버에는 기록이 남음)
    }
  }
}
