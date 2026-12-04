"use client";

// 계정 삭제(탈퇴) 화면. 스토어 정책(구글 플레이 · 앱 스토어)상 앱 · 웹 안에서 직접 탈퇴할 수 있어야 해서 만들었습니다.
// 구글 플레이의 "계정 삭제 요청 주소" 로도 이 화면(/account)을 적습니다. (docs/store-release.md)
import Link from "next/link";
import { useState } from "react";
import { CheckCircle2, Info, LogIn, Trash2 } from "lucide-react";
import { useAuth } from "@/components/AuthProvider";
import { Loading } from "@/components/States";
import { btnDanger, btnOutline, btnPrimary, card, inputClass } from "@/components/ui";
import { useDeleteAccount } from "@/hooks/useDeleteAccount";
import { confirmMatches } from "@/lib/account";
import { ACCOUNT_TEXT as T } from "@/lib/brand";

export default function AccountPage() {
  const auth = useAuth();
  const remove = useDeleteAccount({ token: auth.token, signOut: auth.signOut });
  const [typed, setTyped] = useState("");

  return (
    <div className="mx-auto max-w-2xl space-y-6">
      <section className="space-y-2">
        <h1 className="text-3xl font-extrabold">{T.pageTitle}</h1>
        <p className="text-muted">{T.intro}</p>
      </section>

      {remove.done ? (
        <section role="status" className={`${card} space-y-3 p-5`}>
          <h2 className="flex items-center gap-2 font-bold">
            <CheckCircle2 size={20} className="text-primary" aria-hidden="true" />
            {T.doneTitle}
          </h2>
          <p className="text-sm text-muted">{T.doneBody}</p>
          <Link href="/" className={btnOutline}>
            {T.home}
          </Link>
        </section>
      ) : (
        <>
          <section className={`${card} space-y-2 p-5`}>
            <ul className="list-inside list-disc space-y-1 text-sm">
              {T.deletes.map((d) => (
                <li key={d}>{d}</li>
              ))}
            </ul>
            <p className="text-sm text-muted">{T.keeps}</p>
          </section>

          {auth.loading ? (
            <Loading />
          ) : !auth.token ? (
            <section className={`${card} space-y-3 p-5`}>
              <h2 className="font-bold">{T.loginTitle}</h2>
              {auth.configured ? (
                <>
                  <p className="text-sm text-muted">{T.loginBody}</p>
                  <button type="button" onClick={() => auth.signInWithGoogle("/account")} className={btnPrimary}>
                    <LogIn size={18} aria-hidden="true" />
                    {T.loginButton}
                  </button>
                </>
              ) : (
                <p className="flex items-start gap-2 rounded-card bg-sand p-3 text-sm text-muted">
                  <Info size={18} className="mt-0.5 shrink-0" aria-hidden="true" />
                  {T.notConfigured}
                </p>
              )}
            </section>
          ) : (
            <section className={`${card} space-y-3 p-5`}>
              {auth.email && <h2 className="font-bold">{T.signedInAs(auth.email)}</h2>}
              <label className="block space-y-2 text-sm font-semibold">
                <span>{T.confirmLabel}</span>
                <input value={typed} onChange={(e) => setTyped(e.target.value)} placeholder={T.confirmWord} className={inputClass} />
              </label>
              {remove.error && (
                <p role="alert" className="text-sm font-semibold text-secondary">
                  {remove.error}
                </p>
              )}
              <button type="button" onClick={remove.run} disabled={!confirmMatches(typed, T.confirmWord) || remove.busy} className={btnDanger}>
                <Trash2 size={18} aria-hidden="true" />
                {remove.busy ? T.busy : T.button}
              </button>
            </section>
          )}
        </>
      )}
    </div>
  );
}
