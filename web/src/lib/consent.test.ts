import { describe, expect, it } from "vitest";
import { afterLoginStep, canAgree, CONSENT_STORAGE_KEY, needsConsentBeforeLogin, readLocalConsent, saveLocalConsent } from "./consent";
import { PRIVACY_TEXT } from "./brand";

function memoryStorage() {
  const data = new Map<string, string>();
  return { getItem: (k: string) => data.get(k) ?? null, setItem: (k: string, v: string) => void data.set(k, v) };
}

describe("개인정보 동의 (docs/privacy.md)", () => {
  it("필수 두 개를 모두 체크해야 동의할 수 있다", () => {
    expect(canAgree({ collect: true, age14: true })).toBe(true);
    expect(canAgree({ collect: true, age14: false })).toBe(false);
    expect(canAgree({ collect: false, age14: true })).toBe(false);
  });

  it("이 기기에 지금 버전 동의가 없으면 로그인 전에 묻는다", () => {
    const storage = memoryStorage();
    expect(needsConsentBeforeLogin(readLocalConsent(storage), PRIVACY_TEXT.version)).toBe(true);
    saveLocalConsent(storage, PRIVACY_TEXT.version);
    expect(storage.getItem(CONSENT_STORAGE_KEY)).toBe(PRIVACY_TEXT.version);
    expect(needsConsentBeforeLogin(readLocalConsent(storage), PRIVACY_TEXT.version)).toBe(false);
    expect(needsConsentBeforeLogin("2000-01-01", PRIVACY_TEXT.version)).toBe(true);
  });

  it("저장소를 못 쓰면(막혀 있으면) 동의 없음으로 보고 오류를 내지 않는다", () => {
    const blocked = {
      getItem: () => {
        throw new Error("blocked");
      },
      setItem: () => {
        throw new Error("blocked");
      },
    };
    expect(readLocalConsent(blocked)).toBeNull();
    expect(() => saveLocalConsent(blocked, "x")).not.toThrow();
    expect(readLocalConsent(null)).toBeNull();
  });

  it("로그인 뒤: 서버 기록이 있으면 끝, 기기에만 있으면 서버에 남기고, 둘 다 없으면 다시 묻는다", () => {
    const current = "2026-12-04";
    expect(afterLoginStep({ current, version: current, agreed_at: "t" }, null)).toBe("done");
    expect(afterLoginStep({ current, version: null, agreed_at: null }, current)).toBe("send");
    expect(afterLoginStep({ current, version: null, agreed_at: null }, null)).toBe("ask");
    expect(afterLoginStep({ current, version: "2000-01-01", agreed_at: "t" }, "2000-01-01")).toBe("ask");
  });
});
