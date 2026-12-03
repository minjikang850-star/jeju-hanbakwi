import { describe, expect, it } from "vitest";
import { cleanMessage, courseLine, fromReply, MAX_HISTORY, MAX_MESSAGE, toHistory, type ChatMessage } from "./chat";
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
    sources: ["해안·포구 47곳 (바당올레)"],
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
