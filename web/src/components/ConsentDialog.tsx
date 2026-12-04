"use client";

// 개인정보 수집·이용 동의 창 (docs/privacy.md 의 2. 동의서). 필수 두 개를 체크해야 동의 버튼이 눌립니다.
// before: 로그인 전 (취소 = 로그인 안 함) / after: 로그인했는데 동의 기록이 없음 (거부 = 로그아웃)
import Link from "next/link";
import { useEffect, useId, useState } from "react";
import { btnOutline, btnPrimary } from "./ui";
import { PRIVACY_TEXT as T } from "@/lib/brand";
import { canAgree } from "@/lib/consent";

type Props = {
  kind: "before" | "after";
  error: string | null;
  busy: boolean;
  onAgree: () => void;
  onDecline: () => void;
};

export function ConsentDialog({ kind, error, busy, onAgree, onDecline }: Props) {
  const titleId = useId();
  const [checks, setChecks] = useState({ collect: false, age14: false });

  // 로그인 전 창은 Esc 로 닫을 수 있습니다. (로그인 뒤 창은 동의하거나 로그아웃해야 해서 닫지 않음)
  useEffect(() => {
    if (kind !== "before") return;
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && onDecline();
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [kind, onDecline]);

  return (
    <div className="fixed inset-0 z-[1000] flex items-end justify-center bg-black/40 p-0 sm:items-center sm:p-4">
      <div
        role="dialog"
        aria-modal="true"
        aria-labelledby={titleId}
        className="max-h-[90vh] w-full max-w-lg overflow-y-auto rounded-t-card bg-surface p-5 shadow-xl sm:rounded-card"
      >
        <h2 id={titleId} className="text-lg font-extrabold">
          {T.dialogTitle}
        </h2>
        <p className="mt-2 text-sm">{kind === "before" ? T.dialogIntro : T.afterIntro}</p>

        <table className="mt-3 w-full border-collapse text-left text-xs">
          <thead>
            <tr className="bg-sand">
              {T.consentTable.head.map((h) => (
                <th key={h} className="border border-line px-2 py-1.5 font-bold">
                  {h}
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {T.consentTable.rows.map((row) => (
              <tr key={row[0]}>
                {row.map((cell) => (
                  <td key={cell} className="border border-line px-2 py-1.5 align-top">
                    {cell}
                  </td>
                ))}
              </tr>
            ))}
          </tbody>
        </table>
        <p className="mt-3 text-xs text-muted">{T.refuse}</p>
        <p className="mt-1 text-xs text-muted">{T.overseas}</p>
        <Link href="/privacy" target="_blank" rel="noopener noreferrer" className="mt-2 inline-block text-xs font-semibold text-secondary hover:underline">
          {T.full}
        </Link>

        <div className="mt-4 space-y-2">
          <Check label={T.checks.collect} checked={checks.collect} onChange={(v) => setChecks((c) => ({ ...c, collect: v }))} autoFocus />
          <Check label={T.checks.age14} checked={checks.age14} onChange={(v) => setChecks((c) => ({ ...c, age14: v }))} />
        </div>
        {error && (
          <p role="alert" className="mt-3 text-sm font-semibold text-secondary">
            {error}
          </p>
        )}

        <div className="mt-5 flex flex-wrap justify-end gap-2">
          <button type="button" onClick={onDecline} className={btnOutline}>
            {kind === "before" ? T.cancel : T.declineAfter}
          </button>
          <button type="button" onClick={onAgree} disabled={!canAgree(checks) || busy} className={btnPrimary}>
            {kind === "before" ? T.agreeLogin : T.agreeAfter}
          </button>
        </div>
      </div>
    </div>
  );
}

function Check({ label, checked, onChange, autoFocus }: { label: string; checked: boolean; onChange: (v: boolean) => void; autoFocus?: boolean }) {
  return (
    <label className="flex cursor-pointer items-start gap-2 text-sm font-semibold">
      <input
        type="checkbox"
        checked={checked}
        onChange={(e) => onChange(e.target.checked)}
        autoFocus={autoFocus}
        className="mt-0.5 size-4 accent-[var(--color-primary)]"
      />
      {label}
    </label>
  );
}
