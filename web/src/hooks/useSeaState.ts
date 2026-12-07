"use client";

// 지금 제주 바다(파도 · 수온 · 물때)를 서버에서 받아 옵니다. 못 받으면 status 가 "error" — 화면은 바다 칸을 숨깁니다.
import { useEffect, useState } from "react";
import { fetchSeaState } from "@/lib/api";
import type { SeaState } from "@/lib/sea";

export function useSeaState(enabled = true) {
  const [sea, setSea] = useState<SeaState | null>(null);
  const [failed, setFailed] = useState(false);

  useEffect(() => {
    if (!enabled) return;
    let alive = true;
    fetchSeaState()
      .then((s) => alive && setSea(s))
      .catch(() => alive && setFailed(true));
    return () => {
      alive = false;
    };
  }, [enabled]);

  const status = !enabled ? "idle" : sea ? "ready" : failed ? "error" : "loading";
  return { sea, status } as const;
}
