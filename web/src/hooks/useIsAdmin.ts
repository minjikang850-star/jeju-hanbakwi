"use client";

// 로그인한 사람이 관리자인지 서버(GET /admin/check)에 묻습니다.
// 화면은 이 값으로 관리자 메뉴를 보일지만 정하고, 실제로 막는 일은 서버가 합니다.
import { useEffect, useState } from "react";
import { checkAdmin } from "@/lib/api";

/** "unknown": 아직 모름(로그인 안 함 · 묻는 중) / "yes" / "no" / "error": 서버에 못 물음 */
export type AdminState = "unknown" | "yes" | "no" | "error";

export function useIsAdmin(token: string | null) {
  const [state, setState] = useState<{ token: string | null; value: AdminState }>({ token: null, value: "unknown" });
  const [tries, setTries] = useState(0);

  useEffect(() => {
    if (!token) return;
    let alive = true;
    checkAdmin(token)
      .then((ok) => alive && setState({ token, value: ok ? "yes" : "no" }))
      .catch(() => alive && setState({ token, value: "error" }));
    return () => {
      alive = false;
    };
  }, [token, tries]);

  // 토큰이 바뀌면(다른 계정 · 로그아웃) 앞 사람의 답을 쓰지 않습니다.
  const value: AdminState = token && state.token === token ? state.value : "unknown";
  return { state: value, retry: () => setTries((n) => n + 1) };
}
