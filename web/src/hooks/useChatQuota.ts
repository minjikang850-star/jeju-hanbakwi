"use client";

// 로그인한 사람의 바당 도우미 남은 횟수 (GET /coast/chat/quota). 답을 하나 받을 때마다 reload 로 다시 받습니다.
// 못 받아도 대화는 그대로 됩니다 (quota 가 null 이면 화면이 남은 횟수 줄을 그리지 않음).
import { useCallback, useEffect, useState } from "react";
import { fetchChatQuota } from "@/lib/api";
import type { ChatQuota } from "@/lib/chat";

export function useChatQuota(token: string | null) {
  const [result, setResult] = useState<{ token: string; quota: ChatQuota | null } | null>(null);
  const [version, setVersion] = useState(0);

  useEffect(() => {
    if (!token) return;
    let alive = true;
    fetchChatQuota(token)
      .then((quota) => alive && setResult({ token, quota }))
      .catch(() => alive && setResult({ token, quota: null }));
    return () => {
      alive = false;
    };
  }, [token, version]);

  const reload = useCallback(() => setVersion((v) => v + 1), []);
  // 로그아웃했거나 다른 계정으로 바뀐 뒤의 옛 값은 쓰지 않습니다.
  return { quota: result && result.token === token ? result.quota : null, reload };
}
