// 계정 삭제(탈퇴)의 순수 계산. 화면 없이 테스트할 수 있게 저장소(localStorage)는 인자로 받습니다.
import { AI_KEY_STORAGE } from "./aiKey";
import { CONSENT_STORAGE_KEY } from "./consent";

type Storage = { removeItem(key: string): void };

/** 실수로 누르지 않게, 확인 낱말을 똑같이 써야 지우기 버튼이 눌립니다. (앞뒤 공백은 봐줌) */
export function confirmMatches(input: string, word: string): boolean {
  return input.trim() === word;
}

/** 탈퇴한 뒤 이 브라우저에 남은 그 사람의 것(동의 여부 · 내 Gemini 키)도 지웁니다. */
export function clearLocalAccountData(storage: Storage | null): void {
  for (const key of [CONSENT_STORAGE_KEY, AI_KEY_STORAGE]) {
    try {
      storage?.removeItem(key);
    } catch {
      // 저장소가 막혀 있으면 지울 것도 없습니다.
    }
  }
}
