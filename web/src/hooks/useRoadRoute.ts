"use client";

// 코스의 장소 순서가 정해지면 서버에 실제 도로 거리·시간을 묻습니다.
// 조건 칩을 빠르게 바꿀 때마다 묻지 않도록 잠깐(0.4초) 기다렸다가, 마지막 순서만 묻습니다.
import { useEffect, useState } from "react";
import { fetchCoastRoute, type CoastRoute } from "@/lib/api";
import type { TravelMode } from "@/lib/course";

export type RoadStatus = "idle" | "loading" | "ready" | "error";

const WAIT_MS = 400;

export function useRoadRoute(ids: number[], mode: TravelMode = "car") {
  // 이동수단이 바뀌어도 다시 묻습니다. (도로 경로는 서버가 기억해 두어 빨리 옵니다)
  const key = `${ids.join(",")}|${mode}`;
  // 어떤 순서(key)에 대한 결과인지 함께 들고 있어서, 코스가 바뀐 뒤 늦게 온 옛 결과를 쓰지 않습니다.
  const [result, setResult] = useState<{ key: string; route: CoastRoute | null; failed: boolean } | null>(null);

  useEffect(() => {
    if (ids.length < 2) return;
    let alive = true;
    const timer = setTimeout(() => {
      fetchCoastRoute(ids, mode)
        .then((route) => alive && setResult({ key, route, failed: false }))
        .catch(() => alive && setResult({ key, route: null, failed: true }));
    }, WAIT_MS);
    return () => {
      alive = false;
      clearTimeout(timer);
    };
    // ids 는 key 가 같으면 같은 순서라서 key 로만 다시 묻습니다.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [key]);

  const current = result?.key === key ? result : null;
  const status: RoadStatus = ids.length < 2 ? "idle" : current === null ? "loading" : current.failed ? "error" : "ready";
  return { route: current?.route ?? null, status };
}
