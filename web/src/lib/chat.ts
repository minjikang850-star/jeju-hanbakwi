// 바당 도우미 챗봇의 자료 모양과 계산(순수 함수). 서버 POST /coast/chat 과 모양이 같습니다 (docs/api.md).

export const MAX_MESSAGE = 500; // 한 번에 보낼 수 있는 글자 수 (서버도 같은 한도로 검사)
export const MAX_HISTORY = 12; // 서버에 함께 보내는 앞 대화 수 (오래된 것부터 잘라 냄)
const MAX_TURN_TEXT = 2000;

export type ChatPlace = { id: number; title: string; kind: string; area: string };
export type ChatReply = { reply: string; places: ChatPlace[]; is_course: boolean; sources: string[] };
export type ChatTurn = { role: "user" | "model"; text: string };

/** 화면에 쌓이는 말풍선 하나. failed 는 서버가 답하지 못한 자리(다시 보내기 버튼이 붙음) */
export type ChatMessage = {
  id: number;
  role: "user" | "model";
  text: string;
  places?: ChatPlace[];
  isCourse?: boolean;
  sources?: string[];
  failed?: boolean;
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
  return { id, role: "model", text: reply.reply, places: reply.places, isCourse: reply.is_course, sources: reply.sources };
}
