"use client";

// 오늘 제주 일출·일몰(한국천문연구원 공식 값)을 서버에서 받아 옵니다.
// 서버에 인증키가 없거나 공식 서비스가 답하지 않으면 status 가 "error" — 화면은 공식 사이트 링크로 안내합니다.
import { useEffect, useState } from "react";
import { fetchSunTimes } from "@/lib/api";
import type { SunTimes } from "@/lib/place";

export function useSunTimes(enabled = true) {
  const [times, setTimes] = useState<SunTimes | null>(null);
  const [failed, setFailed] = useState(false);

  useEffect(() => {
    if (!enabled) return;
    let alive = true;
    fetchSunTimes()
      .then((t) => alive && setTimes(t))
      .catch(() => alive && setFailed(true));
    return () => {
      alive = false;
    };
  }, [enabled]);

  const status = !enabled ? "idle" : times ? "ready" : failed ? "error" : "loading";
  return { times, status } as const;
}
