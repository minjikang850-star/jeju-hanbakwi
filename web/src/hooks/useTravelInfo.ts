"use client";

// 장소 한 곳의 여행 정보(한국관광공사 공식 값)를 서버에서 받아 옵니다.
import { useEffect, useState } from "react";
import { fetchTravelInfo } from "@/lib/api";
import type { TravelInfo } from "@/lib/place";

export function useTravelInfo(placeId: number | null) {
  const [result, setResult] = useState<{ id: number; info: TravelInfo | null; failed: boolean } | null>(null);

  useEffect(() => {
    if (placeId === null) return;
    let alive = true;
    fetchTravelInfo(placeId)
      .then((info) => alive && setResult({ id: placeId, info, failed: false }))
      .catch(() => alive && setResult({ id: placeId, info: null, failed: true }));
    return () => {
      alive = false;
    };
  }, [placeId]);

  // 다른 장소로 옮겨 간 뒤 늦게 온 옛 결과는 쓰지 않습니다.
  const current = result?.id === placeId ? result : null;
  const status = placeId === null ? "idle" : current === null ? "loading" : current.failed ? "error" : "ready";
  return { info: current?.info ?? null, status } as const;
}
