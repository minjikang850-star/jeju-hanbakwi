"use client";

// 구글 로그인(가입) 앞뒤의 개인정보 동의 절차 (docs/privacy.md 의 "동의 받는 절차").
// AuthProvider 안에서 씁니다. (useAuth 는 AuthProvider 안쪽 화면에서만 쓸 수 있어서 토큰·로그인 함수를 인자로 받음)
//  - 로그인 전: 이 브라우저에 지금 버전 동의가 없으면 동의 창 → 동의하면 저장하고 구글 로그인
//  - 로그인 뒤: 서버 기록을 보고, 기기에서 동의했으면 서버에 남기고, 어디에도 없으면 동의 창을 다시 (거부하면 로그아웃)
import { useCallback, useEffect, useRef, useState } from "react";
import { ApiError, fetchConsent, putConsent } from "@/lib/api";
import { PRIVACY_TEXT } from "@/lib/brand";
import { afterLoginStep, needsConsentBeforeLogin, readLocalConsent, saveLocalConsent } from "@/lib/consent";

/** 동의 창의 모양: before = 로그인 전(next: 로그인 뒤 돌아올 경로) / after = 로그인했는데 동의 기록이 없음 */
export type ConsentMode = { kind: "before"; next: string } | { kind: "after" } | null;

const storage = () => (typeof window === "undefined" ? null : window.localStorage);

type Options = {
  userId: string | null;
  token: string | null;
  signIn: (next: string) => Promise<void>;
  signOut: () => Promise<void>;
};

export function useConsentGate({ userId, token, signIn, signOut }: Options) {
  const [mode, setMode] = useState<ConsentMode>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  // 토큰은 한 시간마다 새로 바뀌어서, 확인은 사람(userId)이 바뀔 때만 하고 토큰은 최신 값을 씁니다.
  const tokenRef = useRef(token);
  useEffect(() => {
    tokenRef.current = token;
  }, [token]);

  /** 로그인 버튼들이 부르는 함수. 동의가 없으면 창을 먼저 띄웁니다. */
  const requestSignIn = useCallback(
    async (next: string) => {
      if (needsConsentBeforeLogin(readLocalConsent(storage()), PRIVACY_TEXT.version)) {
        setError(null);
        setMode({ kind: "before", next });
        return;
      }
      await signIn(next);
    },
    [signIn],
  );

  // 로그인한 사람이 바뀌면 서버의 동의 기록을 확인합니다. 서버가 꺼져 있으면 넘어가고 다음에 다시 봅니다.
  useEffect(() => {
    const current = tokenRef.current;
    if (!userId || !current) return;
    let alive = true;
    fetchConsent(current)
      .then((server) => {
        if (!alive) return;
        const step = afterLoginStep(server, readLocalConsent(storage()));
        if (step === "send") putConsent(current, server.current).catch(() => {});
        if (step === "ask") setMode({ kind: "after" });
      })
      .catch(() => {});
    return () => {
      alive = false;
    };
  }, [userId]);

  async function agree() {
    if (!mode) return;
    saveLocalConsent(storage(), PRIVACY_TEXT.version);
    if (mode.kind === "before") {
      setMode(null);
      await signIn(mode.next); // 로그인 뒤 위 effect 가 서버에 기록을 남깁니다.
      return;
    }
    const current = tokenRef.current;
    if (!current) return setMode(null);
    setBusy(true);
    try {
      await putConsent(current, PRIVACY_TEXT.version);
      setMode(null);
    } catch (e) {
      setError(e instanceof ApiError && e.code === "old_version" ? e.message : PRIVACY_TEXT.saveError);
    } finally {
      setBusy(false);
    }
  }

  /** before: 창만 닫음(로그인 안 함) / after: 동의하지 않으면 로그아웃 */
  async function decline() {
    const wasAfter = mode?.kind === "after";
    setMode(null);
    if (wasAfter) await signOut();
  }

  return { mode, error, busy, requestSignIn, agree, decline };
}
