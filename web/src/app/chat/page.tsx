"use client";

// 바당 도우미 챗봇. 서버 POST /coast/chat(Gemini)에 묻고, 답에 나온 장소는 상세 화면으로 이어 줍니다.
// 로그인해야 물을 수 있고(계정마다 무료 3번), 그 뒤에는 "내 Gemini 키" 를 넣어 계속 씁니다. (docs/api.md)
import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import { Info, LogIn, LogOut, Loader2, RotateCcw, Send } from "lucide-react";
import { useAuth } from "@/components/AuthProvider";
import { ChatBubble } from "@/components/ChatBubble";
import { ChatKeySettings } from "@/components/ChatKeySettings";
import { Loading } from "@/components/States";
import { btnPrimary, card, chip, inputClass } from "@/components/ui";
import { useAiKey } from "@/hooks/useAiKey";
import { useChat } from "@/hooks/useChat";
import { useChatQuota } from "@/hooks/useChatQuota";
import { MAX_MESSAGE, quotaLine } from "@/lib/chat";
import { ACCOUNT_TEXT, CHAT_TEXT } from "@/lib/brand";

export default function ChatPage() {
  const auth = useAuth();
  const aiKey = useAiKey(auth.token);
  const { quota, reload } = useChatQuota(auth.token);
  const chat = useChat({ token: auth.token, aiKey: aiKey.key, onAnswered: reload });
  const [draft, setDraft] = useState("");
  const endRef = useRef<HTMLDivElement>(null);
  const tooLong = draft.trim().length > MAX_MESSAGE;
  const last = chat.messages.at(-1);
  // 내 키 칸은 키가 있거나, 무료를 다 썼거나, 방금 키 때문에 실패했을 때 펼쳐 둡니다.
  const needKey = aiKey.hasKey || quota?.free_left === 0 || (last?.failed && (last.failure === "free_limit" || last.failure === "bad_key"));

  // 새 말풍선이 생기면 맨 아래가 보이게 내립니다.
  useEffect(() => {
    endRef.current?.scrollIntoView({ behavior: "smooth", block: "end" });
  }, [chat.messages.length, chat.sending]);

  const submit = (e: React.FormEvent) => {
    e.preventDefault();
    if (chat.send(draft)) setDraft("");
  };

  const signedIn = Boolean(auth.token);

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
        {signedIn && auth.email && (
          <p className="flex flex-wrap items-center gap-2 text-xs text-muted">
            {CHAT_TEXT.signedInAs(auth.email)}
            <button type="button" onClick={auth.signOut} className="inline-flex items-center gap-1 font-semibold hover:text-ink">
              <LogOut size={13} aria-hidden="true" />
              {CHAT_TEXT.signOut}
            </button>
            <Link href="/account" className="font-semibold hover:text-ink">
              {ACCOUNT_TEXT.link}
            </Link>
          </p>
        )}
      </section>

      {auth.loading ? (
        <Loading />
      ) : !signedIn ? (
        <LoginCard configured={auth.configured} onSignIn={() => auth.signInWithGoogle("/chat")} />
      ) : (
        <>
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
              <ChatBubble key={m.id} message={m} onRetry={chat.retry} canRetry={m.id === last?.id && !chat.sending} />
            ))}
            {chat.sending && (
              <p role="status" className="flex items-center gap-2 text-sm text-muted">
                <Loader2 size={16} className="animate-spin" aria-hidden="true" />
                {CHAT_TEXT.sending}
              </p>
            )}
            <div ref={endRef} />
          </section>

          {needKey ? (
            <ChatKeySettings aiKey={aiKey} />
          ) : (
            <details className="text-sm">
              <summary className="cursor-pointer font-semibold text-muted hover:text-ink">{CHAT_TEXT.key.title}</summary>
              <div className="mt-2">
                <ChatKeySettings aiKey={aiKey} />
              </div>
            </details>
          )}

          {/* 입력칸: 휴대폰에서는 하단 탭 바로 위에 붙어 있게 */}
          <form onSubmit={submit} className="sticky bottom-16 z-30 space-y-1 rounded-card border border-line bg-sand/95 p-2 backdrop-blur md:bottom-4">
            {quota && <p className="px-3 text-xs text-muted">{quotaLine(quota, aiKey.hasKey)}</p>}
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
        </>
      )}

      <p className="text-xs text-muted">{CHAT_TEXT.notice}</p>
    </div>
  );
}

/** 로그인 전: 왜 로그인하는지 + 구글 로그인 단추 (설정이 없으면 안내만) */
function LoginCard({ configured, onSignIn }: { configured: boolean; onSignIn: () => void }) {
  return (
    <section className={`${card} space-y-3 p-5`}>
      <h2 className="font-bold">{CHAT_TEXT.loginTitle}</h2>
      <p className="text-sm text-muted">{CHAT_TEXT.loginBody}</p>
      <ul className="list-inside list-disc text-sm text-muted">
        {CHAT_TEXT.examples.map((q) => (
          <li key={q}>{q}</li>
        ))}
      </ul>
      {configured ? (
        <button type="button" onClick={onSignIn} className={btnPrimary}>
          <LogIn size={18} aria-hidden="true" />
          {CHAT_TEXT.loginButton}
        </button>
      ) : (
        <p className="flex items-start gap-2 rounded-card bg-sand p-3 text-sm text-muted">
          <Info size={18} className="mt-0.5 shrink-0" aria-hidden="true" />
          {CHAT_TEXT.loginNotConfigured}
        </p>
      )}
    </section>
  );
}
