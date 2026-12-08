"use client";

// 해안 화면과 코스 화면이 함께 쓰는 "서버에서 해안·포구 받아오기".
// 불러오는 중 · 오류 · 완료 세 상태를 돌려주고, 오류면 retry 로 다시 부를 수 있습니다.
import { useCallback, useEffect, useState } from "react";
import { fetchCoastPlaces } from "@/lib/api";
import type { CoastPlace } from "@/lib/coast";

export type LoadStatus = "loading" | "error" | "ready";

export function useCoastPlaces() {
  const [places, setPlaces] = useState<CoastPlace[]>([]);
  const [status, setStatus] = useState<LoadStatus>("loading");
  const [attempt, setAttempt] = useState(0);

  useEffect(() => {
    let alive = true; // 화면을 떠난 뒤 늦게 온 응답은 버립니다.
    fetchCoastPlaces()
      .then((items) => {
        if (!alive) return;
        setPlaces(items);
        setStatus("ready");
      })
      .catch(() => alive && setStatus("error"));
    return () => {
      alive = false;
    };
  }, [attempt]);

  const retry = useCallback(() => {
    setStatus("loading");
    setAttempt((n) => n + 1);
  }, []);

  return { places, status, retry };
}
