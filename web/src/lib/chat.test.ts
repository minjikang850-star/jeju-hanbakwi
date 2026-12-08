import { describe, expect, it } from "vitest";
import { cleanMessage, courseLine, failureOf, fromReply, MAX_HISTORY, MAX_MESSAGE, quotaLine, toHistory, type ChatMessage } from "./chat";
import { CHAT_TEXT } from "./brand";

const msg = (id: number, role: "user" | "model", text: string, failed = false): ChatMessage => ({ id, role, text, failed });

describe("cleanMessage", () => {
  it("앞뒤 빈칸을 지운다", () => {
    expect(cleanMessage("  노을 명소  ")).toBe("노을 명소");
  });
  it("빈 글·빈칸만·너무 긴 글은 보내지 않는다", () => {
    expect(cleanMessage("")).toBeNull();
    expect(cleanMessage("   ")).toBeNull();
    expect(cleanMessage("가".repeat(MAX_MESSAGE + 1))).toBeNull();
    expect(cleanMessage("가".repeat(MAX_MESSAGE))).not.toBeNull();
  });
});

describe("toHistory", () => {
  it("실패한 말풍선은 빼고 역할·글만 보낸다", () => {
    const h = toHistory([msg(1, "user", "협재 어때?"), msg(2, "model", "예뻐요"), msg(3, "user", "주차는?"), msg(4, "model", "", true)]);
    expect(h).toEqual([
      { role: "user", text: "협재 어때?" },
      { role: "model", text: "예뻐요" },
      { role: "user", text: "주차는?" },
    ]);
  });
  it("최근 MAX_HISTORY 개만 보낸다 (서버 한도 12)", () => {
    const many = Array.from({ length: 20 }, (_, i) => msg(i, i % 2 ? "model" : "user", `말 ${i}`));
    const h = toHistory(many);
    expect(h).toHaveLength(MAX_HISTORY);
    expect(h.at(-1)?.text).toBe("말 19");
  });
  it("긴 글은 2000자로 자른다", () => {
    expect(toHistory([msg(1, "model", "가".repeat(3000))])[0].text).toHaveLength(2000);
  });
});

describe("답 → 말풍선", () => {
  const reply = {
    reply: "한림항에서 협재로 가요.",
    places: [
      { id: 17, title: "한림항", kind: "포구", area: "서부" },
      { id: 2, title: "협재해수욕장", kind: "해변", area: "서부" },
    ],
    is_course: true,
    sources: ["바당올레 해안·포구 장소 목록"],
  };
  it("서버 답을 그대로 옮긴다", () => {
    const m = fromReply(7, reply);
    expect(m).toMatchObject({ id: 7, role: "model", text: reply.reply, isCourse: true, sources: reply.sources });
    expect(m.places?.map((p) => p.id)).toEqual([17, 2]);
  });
  it("코스는 들르는 순서로 한 줄", () => {
    expect(courseLine(reply.places)).toBe("한림항 → 협재해수욕장");
  });
});

describe("챗봇 문구 (brand.ts CHAT_TEXT)", () => {
  it("예시 질문은 챗봇이 하는 일마다 하나씩, 보낼 수 있는 길이", () => {
    expect(CHAT_TEXT.examples.length).toBeGreaterThanOrEqual(4);
    for (const e of CHAT_TEXT.examples) expect(cleanMessage(e)).toBe(e);
  });
});

describe("로그인 · 무료 횟수 (docs/api.md 의 POST /coast/chat)", () => {
  const quota = { free_limit: 3, free_used: 1, free_left: 2, per_minute: 5, per_day: 30, today_used: 4 };
  it("서버 오류 code → 실패 종류, 모르는 code 는 down", () => {
    expect(failureOf("free_limit")).toBe("free_limit");
    expect(failureOf("rate_limit")).toBe("rate_limit");
    expect(failureOf("bad_key")).toBe("bad_key");
    expect(failureOf("login")).toBe("login");
    expect(failureOf("ai_unavailable")).toBe("down");
    expect(failureOf(null)).toBe("down");
  });
  it("남은 횟수 한 줄: 무료 남음 · 다 씀 · 내 키", () => {
    expect(quotaLine(quota, false)).toBe("무료 2번 남았어요 (전체 3번) · 오늘 4/30번");
    expect(quotaLine({ ...quota, free_used: 3, free_left: 0 }, false)).toContain("무료 3번을 다 썼어요");
    expect(quotaLine({ ...quota, free_left: 0 }, true)).toBe("내 키로 묻는 중 · 오늘 4/30번");
  });
  it("실패 종류마다 화면 문구가 있다", () => {
    for (const f of ["login", "free_limit", "rate_limit", "bad_key", "down"] as const) {
      expect(CHAT_TEXT.failures[f].title).toBeTruthy();
    }
  });
});

describe("공식 링크 (서버가 고른 links)", () => {
  it("답의 links 를 말풍선에 옮기고, 옛 서버(links 없음)면 빈 목록", () => {
    const base = { reply: "배는 공식 링크에서 확인하세요.", places: [], is_course: false, sources: [] };
    const link = { label: "오늘 배가 뜨나요?", url: "https://komsa.or.kr/" };
    expect(fromReply(1, { ...base, links: [link] }).links).toEqual([link]);
    expect(fromReply(2, base).links).toEqual([]);
  });
});
