"use client";

// 바당 도우미 대화 상태: 말풍선 목록, 보내는 중인지, 보내기·다시 보내기·새 대화.
import { useRef, useState } from "react";
import { sendChat } from "@/lib/api";
import { cleanMessage, fromReply, toHistory, type ChatMessage } from "@/lib/chat";

export function useChat() {
  const [messages, setMessages] = useState<ChatMessage[]>([]);
  const [sending, setSending] = useState(false);
  const nextId = useRef(1);
  // "새 대화" 를 누른 뒤 늦게 온 옛 답은 버리기 위한 대화 번호
  const session = useRef(0);

  async function ask(text: string, before: ChatMessage[]) {
    const mine = session.current;
    setSending(true);
    try {
      const reply = await sendChat(text, toHistory(before));
      if (mine === session.current) setMessages((m) => [...m, fromReply(nextId.current++, reply)]);
    } catch {
      // 실패 자리를 말풍선으로 남겨 "다시 보내기" 를 누를 수 있게 합니다. (앞 대화로는 보내지 않음)
      if (mine === session.current) setMessages((m) => [...m, { id: nextId.current++, role: "model", text: "", failed: true }]);
    } finally {
      if (mine === session.current) setSending(false);
    }
  }

  /** 보냈으면 true. 빈 글·너무 긴 글·보내는 중에는 보내지 않습니다. */
  function send(raw: string): boolean {
    const text = cleanMessage(raw);
    if (!text || sending) return false;
    const before = messages.filter((m) => !m.failed);
    setMessages([...before, { id: nextId.current++, role: "user", text }]);
    void ask(text, before);
    return true;
  }

  /** 실패한 자리를 지우고 마지막 내 말을 다시 보냅니다. */
  function retry() {
    const lastUser = [...messages].reverse().find((m) => m.role === "user");
    if (!lastUser || sending) return;
    const kept = messages.filter((m) => !m.failed);
    setMessages(kept);
    void ask(lastUser.text, kept.slice(0, kept.lastIndexOf(lastUser)));
  }

  function reset() {
    session.current += 1;
    setMessages([]);
    setSending(false);
  }

  return { messages, sending, send, retry, reset };
}
