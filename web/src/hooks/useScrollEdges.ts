"use client";

// 가로로 넘기는 줄(카드 줄 · 해시태그 줄)이 지금 맨 앞/맨 끝인지 알려 주고, 한 화면씩 넘기는 move 를 줍니다.
// 스크롤바를 숨겨 두어서 마우스로는 넘길 방법이 없던 문제를 ◀ ▶ 버튼으로 풀 때 씁니다.
import { useCallback, useEffect, useRef, useState } from "react";

export function useScrollEdges<T extends HTMLElement>(deps: unknown) {
  const ref = useRef<T>(null);
  const [edge, setEdge] = useState({ start: true, end: false });

  const update = useCallback(() => {
    const el = ref.current;
    if (!el) return;
    setEdge({ start: el.scrollLeft <= 4, end: el.scrollLeft + el.clientWidth >= el.scrollWidth - 4 });
  }, []);

  useEffect(() => {
    update();
    window.addEventListener("resize", update);
    return () => window.removeEventListener("resize", update);
  }, [update, deps]);

  // 보이는 폭의 80% 만큼 넘깁니다. (다음 것이 조금 걸쳐 보여 이어진다는 걸 알 수 있게)
  const move = (dir: 1 | -1) => {
    const el = ref.current;
    if (el) el.scrollBy({ left: dir * el.clientWidth * 0.8, behavior: "smooth" });
  };

  return { ref, edge, update, move };
}
