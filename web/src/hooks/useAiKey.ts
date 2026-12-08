"use client";

// 이 브라우저에 보관한 내 Gemini 키를 읽고 · 저장하고 · 지우고 · 서버에 확인합니다. (main 브랜치의 useAiKey 와 같음)
// 보관 규칙은 lib/aiKey.ts, 서버 호출은 lib/api.ts. 다른 탭에서 바뀌어도 따라가도록 localStorage 를 구독합니다.
import { useCallback, useState, useSyncExternalStore } from "react";
import { ApiError, checkAiKey } from "@/lib/api";
import { clearKey, loadKey, maskKey, saveKey, type SaveResult } from "@/lib/aiKey";

const CHANGED = "jeju-hanbakwi:ai-key-changed"; // 같은 탭 안에서 바뀐 것을 알리는 신호

function subscribe(onChange: () => void) {
  window.addEventListener("storage", onChange); // 다른 탭에서 바뀜
  window.addEventListener(CHANGED, onChange); // 이 탭에서 바뀜
  return () => {
    window.removeEventListener("storage", onChange);
    window.removeEventListener(CHANGED, onChange);
  };
}

export type KeyCheckState = { state: "idle" } | { state: "checking" } | { state: "done"; ok: boolean; message: string };

export function useAiKey(token: string | null) {
  // 서버가 만든 첫 화면에서는 null(키 없음). 브라우저에서 이어 붙은 뒤 실제 값으로 바뀝니다.
  const key = useSyncExternalStore(subscribe, () => loadKey(window.localStorage), () => null);
  const [check, setCheck] = useState<KeyCheckState>({ state: "idle" });

  const save = useCallback((raw: string): SaveResult => {
    const result = saveKey(window.localStorage, raw);
    if (result.ok) {
      setCheck({ state: "idle" });
      window.dispatchEvent(new Event(CHANGED));
    }
    return result;
  }, []);

  const clear = useCallback(() => {
    clearKey(window.localStorage);
    setCheck({ state: "idle" });
    window.dispatchEvent(new Event(CHANGED));
  }, []);

  /** 보관한 키가 쓸 수 있는 키인지 서버에 묻습니다. (로그인 필요) */
  const runCheck = useCallback(async () => {
    const current = loadKey(window.localStorage);
    if (!current || !token) return;
    setCheck({ state: "checking" });
    try {
      const result = await checkAiKey(token, current);
      setCheck({ state: "done", ok: result.ok, message: result.message });
    } catch (e) {
      setCheck({ state: "done", ok: false, message: e instanceof ApiError ? e.message : "키를 확인하지 못했어요." });
    }
  }, [token]);

  return { key, hasKey: key !== null, masked: key ? maskKey(key) : null, save, clear, check, runCheck };
}
