// 개인정보 수집·이용 동의의 순수 계산 (docs/privacy.md 의 "동의 받는 절차").
// 화면 없이 테스트할 수 있게 저장소(localStorage)는 인자로 받습니다.

/** 이 브라우저에 "몇 버전에 동의했는지" 를 두는 이름. 값은 버전 날짜뿐입니다. */
export const CONSENT_STORAGE_KEY = "badang-consent";

/** 서버 GET /me/consent 의 답 (docs/api.md) */
export type ServerConsent = { current: string; version: string | null; agreed_at: string | null };

export type ConsentChecks = { collect: boolean; age14: boolean };

type Storage = { getItem(key: string): string | null; setItem(key: string, value: string): void };

/** 이 기기에 저장한 동의 버전 (없거나 저장소를 못 쓰면 null) */
export function readLocalConsent(storage: Storage | null): string | null {
  try {
    return storage?.getItem(CONSENT_STORAGE_KEY) ?? null;
  } catch {
    return null; // 사생활 보호 모드 등에서 저장소를 막아 둔 경우
  }
}

export function saveLocalConsent(storage: Storage | null, version: string): void {
  try {
    storage?.setItem(CONSENT_STORAGE_KEY, version);
  } catch {
    // 저장하지 못해도 이번 로그인은 진행합니다. (서버에는 기록이 남음)
  }
}

/** 필수 두 개를 모두 체크해야 동의 버튼을 누를 수 있습니다. */
export function canAgree(checks: ConsentChecks): boolean {
  return checks.collect && checks.age14;
}

/** 로그인 전: 이 기기에 지금 버전 동의가 없으면 동의 창을 먼저 보여 줍니다. */
export function needsConsentBeforeLogin(localVersion: string | null, version: string): boolean {
  return localVersion !== version;
}

/**
 * 로그인 뒤 할 일.
 * - done: 서버에 지금 버전 기록이 있음
 * - send: 이 기기에서 방금(또는 전에) 동의함 → 서버에 기록만 남김
 * - ask: 어디에도 지금 버전 동의가 없음 (동의 절차 전에 가입한 사람 · 동의서가 바뀜) → 동의 창 다시
 */
export function afterLoginStep(server: ServerConsent, localVersion: string | null): "done" | "send" | "ask" {
  if (server.version === server.current) return "done";
  if (localVersion === server.current) return "send";
  return "ask";
}
