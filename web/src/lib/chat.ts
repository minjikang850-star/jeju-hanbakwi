// 바당 도우미 챗봇의 자료 모양과 계산(순수 함수). 서버 POST /coast/chat 과 모양이 같습니다 (docs/api.md).

import { CHAT_TEXT } from "./brand";

export const MAX_MESSAGE = 500; // 한 번에 보낼 수 있는 글자 수 (서버도 같은 한도로 검사)
export const MAX_HISTORY = 12; // 서버에 함께 보내는 앞 대화 수 (오래된 것부터 잘라 냄)
const MAX_TURN_TEXT = 2000;

export type ChatPlace = { id: number; title: string; kind: string; area: string };
export type ChatLink = { label: string; url: string };
/** links: 바뀌는 정보를 확인할 공식 링크 (서버가 정함, 옛 서버는 보내지 않을 수 있음) */
export type ChatReply = { reply: string; places: ChatPlace[]; is_course: boolean; sources: string[]; links?: ChatLink[] };
export type ChatTurn = { role: "user" | "model"; text: string };

/** 화면에 쌓이는 말풍선 하나. failed 는 서버가 답하지 못한 자리(다시 보내기 버튼이 붙음) */
export type ChatMessage = {
  id: number;
  role: "user" | "model";
  text: string;
  places?: ChatPlace[];
  isCourse?: boolean;
  sources?: string[];
  links?: ChatLink[];
  failed?: boolean;
  /** failed 일 때 무엇 때문인지 (화면 문구가 달라짐) */
  failure?: ChatFailure;
};

/** 보낼 수 있는 글이면 앞뒤 빈칸을 지운 글, 아니면 null (빈 글·너무 긴 글) */
export function cleanMessage(text: string): string | null {
  const t = text.trim();
  return t.length > 0 && t.length <= MAX_MESSAGE ? t : null;
}

/** 서버에 보낼 앞 대화: 실패한 말풍선은 빼고, 최근 MAX_HISTORY 개만, 너무 긴 글은 자릅니다. */
export function toHistory(messages: ChatMessage[]): ChatTurn[] {
  return messages
    .filter((m) => !m.failed)
    .slice(-MAX_HISTORY)
    .map((m) => ({ role: m.role, text: m.text.slice(0, MAX_TURN_TEXT) }));
}

/** 코스 답의 들르는 순서 한 줄: "한림항 → 협재해수욕장" */
export function courseLine(places: ChatPlace[]): string {
  return places.map((p) => p.title).join(" → ");
}

/** 서버 답 → 말풍선 */
export function fromReply(id: number, reply: ChatReply): ChatMessage {
  return {
    id,
    role: "model",
    text: reply.reply,
    places: reply.places,
    isCourse: reply.is_course,
    sources: reply.sources,
    links: reply.links ?? [],
  };
}

/** 서버 GET /coast/chat/quota (docs/api.md) */
export type ChatQuota = {
  free_limit: number;
  free_used: number;
  free_left: number;
  per_minute: number;
  per_day: number;
  today_used: number;
};
export type KeyCheck = { ok: boolean; message: string };

/** 실패한 말풍선이 어떤 실패인지. 서버 오류 code 와 같은 이름 (그 밖은 "down": 서버·AI 가 답하지 못함) */
export type ChatFailure = "login" | "free_limit" | "rate_limit" | "bad_key" | "down";

export function failureOf(code: string | null | undefined): ChatFailure {
  return code === "login" || code === "free_limit" || code === "rate_limit" || code === "bad_key" ? code : "down";
}

/** 입력칸 위에 보여 줄 남은 횟수 한 줄. 내 키를 쓰면 무료 횟수를 쓰지 않습니다. (문구는 brand.ts) */
export function quotaLine(quota: ChatQuota, usingOwnKey: boolean): string {
  const today = CHAT_TEXT.quota.today(quota.today_used, quota.per_day);
  if (usingOwnKey) return `${CHAT_TEXT.quota.ownKey} · ${today}`;
  if (quota.free_left > 0) return `${CHAT_TEXT.quota.freeLeft(quota.free_left, quota.free_limit)} · ${today}`;
  return CHAT_TEXT.quota.freeUsedUp(quota.free_limit);
}
