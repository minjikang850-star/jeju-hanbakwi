"use client";

// 바당 도우미 챗봇. 서버 POST /coast/chat(Gemini)에 묻고, 답에 나온 장소는 상세 화면으로 이어 줍니다.
import { useEffect, useRef, useState } from "react";
import { Loader2, RotateCcw, Send } from "lucide-react";
import { ChatBubble } from "@/components/ChatBubble";
import { btnPrimary, chip, inputClass } from "@/components/ui";
import { useChat } from "@/hooks/useChat";
import { MAX_MESSAGE } from "@/lib/chat";
import { CHAT_TEXT } from "@/lib/brand";

export default function ChatPage() {
  const chat = useChat();
  const [draft, setDraft] = useState("");
  const endRef = useRef<HTMLDivElement>(null);
  const tooLong = draft.trim().length > MAX_MESSAGE;
  const lastId = chat.messages.at(-1)?.id;

  // 새 말풍선이 생기면 맨 아래가 보이게 내립니다.
  useEffect(() => {
    endRef.current?.scrollIntoView({ behavior: "smooth", block: "end" });
  }, [chat.messages.length, chat.sending]);

  const submit = (e: React.FormEvent) => {
    e.preventDefault();
    if (chat.send(draft)) setDraft("");
  };

  return (
    <div className="mx-auto max-w-3xl space-y-6">
      <section className="space-y-2">
        <p className="text-sm font-semibold text-secondary">{CHAT_TEXT.eyebrow}</p>
        <div className="flex items-start justify-between gap-3">
          <h1 className="text-3xl font-extrabold md:text-4xl">{CHAT_TEXT.title}</h1>
          {chat.messages.length > 0 && (
            <button type="button" onClick={chat.reset} className="mt-1 inline-flex shrink-0 items-center gap-1 text-sm font-semibold text-muted hover:text-ink">
              <RotateCcw size={15} aria-hidden="true" />
              {CHAT_TEXT.reset}
            </button>
          )}
        </div>
        <p className="text-muted">{CHAT_TEXT.subtitle}</p>
      </section>

      {/* 대화가 비어 있을 때: 하는 일마다 예시 질문 */}
      {chat.messages.length === 0 && (
        <section aria-label={CHAT_TEXT.examplesLabel} className="space-y-3">
          <p className="text-sm font-semibold">{CHAT_TEXT.examplesLabel}</p>
          <div className="flex flex-wrap gap-2">
            {CHAT_TEXT.examples.map((q) => (
              <button key={q} type="button" onClick={() => chat.send(q)} className={chip(false)}>
                {q}
              </button>
            ))}
          </div>
          <p className="text-xs text-muted">{CHAT_TEXT.followUpHint}</p>
        </section>
      )}

      <section aria-label="대화" aria-live="polite" className="space-y-3">
        {chat.messages.map((m) => (
          <ChatBubble key={m.id} message={m} onRetry={chat.retry} canRetry={m.id === lastId && !chat.sending} />
        ))}
        {chat.sending && (
          <p role="status" className="flex items-center gap-2 text-sm text-muted">
            <Loader2 size={16} className="animate-spin" aria-hidden="true" />
            {CHAT_TEXT.sending}
          </p>
        )}
        <div ref={endRef} />
      </section>

      {/* 입력칸: 휴대폰에서는 하단 탭 바로 위에 붙어 있게 */}
      <form onSubmit={submit} className="sticky bottom-16 z-30 space-y-1 rounded-card border border-line bg-sand/95 p-2 backdrop-blur md:bottom-4">
        <div className="flex gap-2">
          <label htmlFor="chat-input" className="sr-only">
            {CHAT_TEXT.inputLabel}
          </label>
          <input
            id="chat-input"
            value={draft}
            onChange={(e) => setDraft(e.target.value)}
            placeholder={CHAT_TEXT.placeholder}
            autoComplete="off"
            className={inputClass}
          />
          <button type="submit" disabled={chat.sending || !draft.trim() || tooLong} className={`${btnPrimary} shrink-0`}>
            <Send size={16} aria-hidden="true" />
            <span className="hidden sm:inline">{CHAT_TEXT.send}</span>
            <span className="sr-only sm:hidden">{CHAT_TEXT.send}</span>
          </button>
        </div>
        {tooLong && <p className="px-3 text-xs text-secondary">{CHAT_TEXT.tooLong}</p>}
      </form>

      <p className="text-xs text-muted">{CHAT_TEXT.notice}</p>
    </div>
  );
}
