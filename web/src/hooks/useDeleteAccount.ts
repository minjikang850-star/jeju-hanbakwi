"use client";

// 계정 삭제(탈퇴): 서버 DELETE /me → 이 브라우저의 동의 · 내 키 지우기 → 로그아웃.
// 로그아웃하면 토큰이 사라져도 "done" 은 남아 있어서 화면이 완료 안내를 계속 보여 줍니다.
import { useState } from "react";
import { deleteAccount } from "@/lib/api";
import { clearLocalAccountData } from "@/lib/account";
import { ACCOUNT_TEXT } from "@/lib/brand";

type Options = { token: string | null; signOut: () => Promise<void> };

export function useDeleteAccount({ token, signOut }: Options) {
  const [busy, setBusy] = useState(false);
  const [done, setDone] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function run() {
    if (!token || busy) return;
    setBusy(true);
    setError(null);
    try {
      await deleteAccount(token);
    } catch {
      setError(ACCOUNT_TEXT.error);
      setBusy(false);
      return;
    }
    clearLocalAccountData(typeof window === "undefined" ? null : window.localStorage);
    setDone(true);
    setBusy(false);
    // 계정이 이미 없어서 Supabase 로그아웃이 실패해도 이 기기의 로그인 정보는 지웁니다. (AuthProvider.signOut)
    await signOut().catch(() => {});
  }

  return { busy, done, error, run };
}
