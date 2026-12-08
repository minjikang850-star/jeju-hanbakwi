"use client";

// 찜한 곳(♥). 장소 상세의 하트와 나만의 바당길 지도가 함께 씁니다.
// 로그인했을 때만 서버(GET /me/saved-places)에서 받아 오고, 하트를 누르면 화면을 먼저 바꾼 뒤 서버에 알립니다.
// (서버가 실패하면 원래대로 되돌리고 오류 글을 보여 줍니다)
import { useCallback, useEffect, useState } from "react";
import { useAuth } from "@/components/AuthProvider";
import { ApiError, fetchSavedPlaces, savePlace, unsavePlace } from "@/lib/api";
import { SAVED_TEXT } from "@/lib/brand";

export type SavedPlacesStatus = "idle" | "loading" | "ready" | "error";

export function useSavedPlaces() {
  const auth = useAuth();
  const token = auth.token;
  const [ids, setIds] = useState<number[]>([]);
  const [status, setStatus] = useState<SavedPlacesStatus>("idle");
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!token) return;
    let alive = true;
    // 토큰이 생기면(로그인) 서버에서 목록을 받아 오는 일이라 effect 에서 상태를 정합니다.
    // eslint-disable-next-line react-hooks/set-state-in-effect
    setStatus("loading");
    fetchSavedPlaces(token)
      .then((list) => {
        if (!alive) return;
        setIds(list);
        setStatus("ready");
      })
      .catch(() => alive && setStatus("error"));
    return () => {
      alive = false;
    };
  }, [token]);

  const toggle = useCallback(
    async (placeId: number, loginNext: string) => {
      if (!token) {
        await auth.signInWithGoogle(loginNext); // 로그인하고 같은 화면으로 돌아옵니다
        return;
      }
      const wasSaved = ids.includes(placeId);
      setError(null);
      setIds((list) => (wasSaved ? list.filter((x) => x !== placeId) : [placeId, ...list]));
      try {
        if (wasSaved) await unsavePlace(token, placeId);
        else await savePlace(token, placeId);
      } catch (e) {
        setIds((list) => (wasSaved ? [placeId, ...list] : list.filter((x) => x !== placeId)));
        setError(e instanceof ApiError ? e.message : SAVED_TEXT.error);
      }
    },
    [auth, token, ids],
  );

  return {
    ids: token ? ids : [], // 로그아웃하면 비어 보이게
    status: token ? status : "idle",
    error,
    loggedIn: Boolean(token),
    toggle,
  };
}
