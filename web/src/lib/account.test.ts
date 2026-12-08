import { describe, expect, it } from "vitest";
import { clearLocalAccountData, confirmMatches } from "./account";
import { AI_KEY_STORAGE } from "./aiKey";
import { ACCOUNT_TEXT } from "./brand";
import { CONSENT_STORAGE_KEY } from "./consent";

describe("계정 삭제 (docs/api.md 의 DELETE /me)", () => {
  it("확인 낱말을 똑같이 써야 지울 수 있다", () => {
    expect(confirmMatches("탈퇴", ACCOUNT_TEXT.confirmWord)).toBe(true);
    expect(confirmMatches("  탈퇴 ", ACCOUNT_TEXT.confirmWord)).toBe(true);
    expect(confirmMatches("", ACCOUNT_TEXT.confirmWord)).toBe(false);
    expect(confirmMatches("탈퇴할래", ACCOUNT_TEXT.confirmWord)).toBe(false);
  });

  it("탈퇴하면 이 브라우저의 동의 여부와 내 키를 지우고 다른 값은 둔다", () => {
    const data = new Map([[CONSENT_STORAGE_KEY, "2026-12-04"], [AI_KEY_STORAGE, "k".repeat(30)], ["other", "1"]]);
    clearLocalAccountData({ removeItem: (k) => void data.delete(k) });
    expect([...data.keys()]).toEqual(["other"]);
  });

  it("저장소가 없거나 막혀 있어도 오류를 내지 않는다", () => {
    expect(() => clearLocalAccountData(null)).not.toThrow();
    const blocked = {
      removeItem: () => {
        throw new Error("blocked");
      },
    };
    expect(() => clearLocalAccountData(blocked)).not.toThrow();
  });
});
