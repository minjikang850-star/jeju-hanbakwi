// 개인정보 수집·이용 동의의 순수 계산 (docs/privacy.md 의 "동의 받는 절차", 웹 lib/consent.ts 와 같은 규칙).
import '../models/consent.dart';

/// 필수 두 개를 모두 체크해야 동의 버튼을 누를 수 있습니다.
bool canAgree({required bool collect, required bool age14}) => collect && age14;

/// 로그인 전: 이 기기에 지금 버전 동의가 없으면 동의 창을 먼저 보여 줍니다.
bool needsConsentBeforeLogin(String? localVersion, String version) => localVersion != version;

/// 로그인 뒤 할 일.
enum AfterLoginStep {
  /// 서버에 지금 버전 기록이 있음
  done,

  /// 이 기기에서 동의함 → 서버에 기록만 남김
  send,

  /// 어디에도 지금 버전 동의가 없음 (동의 절차 전에 가입한 사람 · 동의서가 바뀜) → 동의 창 다시
  ask,
}

AfterLoginStep afterLoginStep(ServerConsent server, String? localVersion) {
  if (server.version == server.current) return AfterLoginStep.done;
  if (localVersion == server.current) return AfterLoginStep.send;
  return AfterLoginStep.ask;
}
