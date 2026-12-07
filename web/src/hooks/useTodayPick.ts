"use client";

// 오늘의 바당 추천을 서버(GET /coast/today)에서 받아 옵니다. 날씨 · 시각 판단은 서버가 하고, 화면은 보여 주기만 합니다.
import { useCallback, useEffect, useState } from "react";
import { fetchTodayPick } from "@/lib/api";
import type { TodayPick } from "@/lib/today";

export function useTodayPick() {
  const [pick, setPick] = useState<TodayPick | null>(null);
  const [failed, setFailed] = useState(false);
  const [tries, setTries] = useState(0);

  useEffect(() => {
    let alive = true;
    fetchTodayPick()
      .then((p) => {
        if (!alive) return;
        setPick(p);
        setFailed(false);
      })
      .catch(() => alive && setFailed(true));
    return () => {
      alive = false;
    };
  }, [tries]);

  const retry = useCallback(() => {
    setFailed(false);
    setTries((n) => n + 1);
  }, []);

  const status = pick ? "ready" : failed ? "error" : "loading";
  return { pick, status, retry } as const;
}
