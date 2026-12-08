"use client";

// 로그인 상태(토큰·이메일)를 화면 전체에 나눠 주고 구글 로그인·로그아웃을 실행합니다. (main 브랜치와 같은 방식)
// 바당 도우미는 계정마다 무료 3번을 세야 해서 로그인이 필요합니다. Supabase 호출은 로그인에만 씁니다.
// 구글 로그인(가입) 앞뒤에 개인정보 수집·이용 동의를 받습니다 (hooks/useConsentGate, docs/privacy.md).
// 화면들은 signInWithGoogle 만 부르면 동의 창이 필요할 때 알아서 먼저 뜹니다.
import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from "react";
import type { Session } from "@supabase/supabase-js";
import { getSupabase, supabaseConfigured } from "@/lib/supabase";
import { ConsentDialog } from "./ConsentDialog";
import { useConsentGate } from "@/hooks/useConsentGate";

type AuthState = {
  /** 세션을 아직 확인하는 중이면 true */
  loading: boolean;
  /** Supabase 설정 값이 있는지 (없으면 로그인 버튼 대신 안내) */
  configured: boolean;
  email: string | null;
  /** 서버 요청의 Authorization: Bearer 에 넣을 토큰. 로그인 전이면 null */
  token: string | null;
  /** next: 로그인을 마치고 돌아올 경로. Supabase 의 Redirect URLs 에도 등록돼 있어야 합니다. */
  signInWithGoogle: (next?: string) => Promise<void>;
  signOut: () => Promise<void>;
};

const AuthContext = createContext<AuthState | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<Session | null>(null);
  // 설정이 없으면 확인할 세션도 없으므로 처음부터 loading=false
  const [loading, setLoading] = useState(supabaseConfigured);

  useEffect(() => {
    const supabase = getSupabase();
    if (!supabase) return;
    // 처음 열 때의 세션 (구글에서 돌아온 직후 주소의 토큰도 여기서 처리됨)
    supabase.auth.getSession().then(({ data }) => {
      setSession(data.session);
      setLoading(false);
    });
    // 로그인·로그아웃·토큰 갱신이 일어날 때마다 알려 줍니다.
    const { data } = supabase.auth.onAuthStateChange((_event, next) => setSession(next));
    return () => data.subscription.unsubscribe();
  }, []);

  // 동의를 받은 뒤 실제로 구글 로그인을 시작하는 함수 (화면에는 아래 gate.requestSignIn 을 나눠 줌)
  const startGoogle = useCallback(async (next: string) => {
    const supabase = getSupabase();
    if (!supabase) return;
    await supabase.auth.signInWithOAuth({ provider: "google", options: { redirectTo: window.location.origin + next } });
  }, []);

  const signOut = useCallback(async () => {
    const supabase = getSupabase();
    if (!supabase) return;
    const { error } = await supabase.auth.signOut();
    // Supabase 에 닿지 못하면 이 기기에 저장된 로그인 정보만이라도 지웁니다.
    if (error) await supabase.auth.signOut({ scope: "local" });
  }, []);

  const gate = useConsentGate({
    userId: session?.user.id ?? null,
    token: session?.access_token ?? null,
    signIn: startGoogle,
    signOut,
  });
  const { requestSignIn } = gate;
  const signInWithGoogle = useCallback((next: string = "/chat") => requestSignIn(next), [requestSignIn]);

  const value = useMemo<AuthState>(
    () => ({
      loading,
      configured: supabaseConfigured,
      email: session?.user.email ?? null,
      token: session?.access_token ?? null,
      signInWithGoogle,
      signOut,
    }),
    [loading, session, signInWithGoogle, signOut],
  );

  return (
    <AuthContext.Provider value={value}>
      {children}
      {gate.mode && (
        <ConsentDialog
          // 창을 새로 열 때마다 체크를 비웁니다.
          key={gate.mode.kind}
          kind={gate.mode.kind}
          error={gate.error}
          busy={gate.busy}
          onAgree={gate.agree}
          onDecline={gate.decline}
        />
      )}
    </AuthContext.Provider>
  );
}

export function useAuth(): AuthState {
  const value = useContext(AuthContext);
  if (!value) throw new Error("useAuth 는 AuthProvider 안에서만 쓸 수 있어요.");
  return value;
}
