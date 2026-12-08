"use client";

// 바당 도우미의 "내 Gemini 키" 묶음 (안내 · 입력 · 저장 · 확인 · 지우기). main 의 AiKeySettings 를 챗봇에 맞춤.
// 키를 다루는 일은 hooks/useAiKey.ts, 여기는 그리기만. 저장한 키는 다시 그리지 않고 앞뒤 4자만 보여 줍니다.
import { useState } from "react";
import { CheckCircle2, KeyRound, ShieldAlert, Trash2 } from "lucide-react";
import { btnOutline, btnPrimary, card, inputClass } from "@/components/ui";
import type { useAiKey } from "@/hooks/useAiKey";
import { CHAT_TEXT } from "@/lib/brand";

const T = CHAT_TEXT.key;

export function ChatKeySettings({ aiKey, onSaved }: { aiKey: ReturnType<typeof useAiKey>; onSaved?: () => void }) {
  const { hasKey, masked, save, clear, check, runCheck } = aiKey;
  const [draft, setDraft] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [savedNow, setSavedNow] = useState(false);

  function submit() {
    const result = save(draft);
    if (result.ok) {
      setDraft(""); // 저장한 키는 입력칸에 남기지 않습니다
      setError(null);
      setSavedNow(true);
      onSaved?.();
    } else {
      setError(result.message);
      setSavedNow(false);
    }
  }

  return (
    <section id="chat-key" aria-labelledby="chat-key-title" className={`${card} space-y-3 p-4`}>
      <h2 id="chat-key-title" className="flex items-center gap-2 font-bold">
        <KeyRound size={18} className="text-primary" aria-hidden="true" />
        {T.title}
      </h2>
      <div className="space-y-1 text-sm text-muted">
        <p>{T.body}</p>
        <p>{T.privacy}</p>
      </div>
      <p className="flex items-start gap-2 rounded-card bg-sand p-3 text-sm">
        <ShieldAlert size={18} className="mt-0.5 shrink-0 text-primary" aria-hidden="true" />
        <span>{T.shared}</span>
      </p>

      {hasKey ? (
        <div className="space-y-3">
          <p className="text-sm">
            <code className="rounded bg-sand px-2 py-0.5">{T.saved(masked ?? "…")}</code>
          </p>
          <div className="flex flex-wrap gap-2">
            <button type="button" onClick={runCheck} disabled={check.state === "checking"} className={btnOutline}>
              <CheckCircle2 size={18} aria-hidden="true" />
              {check.state === "checking" ? T.checking : T.check}
            </button>
            <button
              type="button"
              onClick={() => {
                clear();
                setSavedNow(false);
              }}
              className={btnOutline}
            >
              <Trash2 size={18} aria-hidden="true" />
              {T.clear}
            </button>
          </div>
          {savedNow && check.state === "idle" && (
            <p role="status" className="text-sm text-secondary">
              {T.savedNow}
            </p>
          )}
          {check.state === "done" && (
            <p role="status" className={`text-sm ${check.ok ? "text-secondary" : "text-primary"}`}>
              {check.message}
            </p>
          )}
        </div>
      ) : (
        <form
          onSubmit={(event) => {
            event.preventDefault();
            submit();
          }}
          className="space-y-2"
        >
          <label className="block space-y-1">
            <span className="text-sm font-semibold">{T.label}</span>
            {/* 글자가 보이지 않게 password 로, 브라우저가 기억하지 않게 autoComplete off */}
            <input
              type="password"
              value={draft}
              onChange={(event) => setDraft(event.target.value)}
              autoComplete="off"
              spellCheck={false}
              placeholder="AIza..."
              className={inputClass}
            />
          </label>
          {error && (
            <p role="alert" className="text-sm text-primary">
              {error}
            </p>
          )}
          <button type="submit" disabled={!draft.trim()} className={btnPrimary}>
            {T.save}
          </button>
        </form>
      )}
    </section>
  );
}
