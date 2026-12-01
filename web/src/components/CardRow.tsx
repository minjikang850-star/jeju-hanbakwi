"use client";

// 가로로 넘기는 카드 줄. 휴대폰은 손가락으로 밀고, 컴퓨터는 양옆의 ◀ ▶ 버튼으로 넘깁니다.
// (스크롤바를 숨겨 두어서 마우스로는 넘길 방법이 없던 문제를 버튼으로 풉니다)
import { ChevronLeft, ChevronRight } from "lucide-react";
import { useCallback, useEffect, useRef, useState } from "react";

export function CardRow({ label, children }: { label: string; children: React.ReactNode }) {
  const listRef = useRef<HTMLUListElement>(null);
  const [edge, setEdge] = useState({ start: true, end: false });

  // 지금 맨 앞/맨 끝인지 보고, 더 갈 곳이 없는 쪽 버튼은 숨깁니다.
  const update = useCallback(() => {
    const el = listRef.current;
    if (!el) return;
    setEdge({ start: el.scrollLeft <= 4, end: el.scrollLeft + el.clientWidth >= el.scrollWidth - 4 });
  }, []);

  useEffect(() => {
    update();
    window.addEventListener("resize", update);
    return () => window.removeEventListener("resize", update);
  }, [update, children]);

  // 보이는 폭의 80% 만큼 넘깁니다. (다음 카드가 조금 걸쳐 보여 이어진다는 걸 알 수 있게)
  const move = (dir: 1 | -1) => {
    const el = listRef.current;
    if (el) el.scrollBy({ left: dir * el.clientWidth * 0.8, behavior: "smooth" });
  };

  const arrow =
    "absolute top-1/3 z-10 hidden size-10 -translate-y-1/2 items-center justify-center rounded-full border border-line bg-surface text-ink shadow-md hover:bg-sand md:flex";

  return (
    <div className="relative">
      <ul
        ref={listRef}
        onScroll={update}
        aria-label={label}
        className="no-scrollbar -mx-4 flex snap-x scroll-px-4 gap-4 overflow-x-auto px-4 pb-2"
      >
        {children}
      </ul>
      {!edge.start && (
        <button type="button" onClick={() => move(-1)} aria-label={`${label} 이전 카드`} className={`${arrow} -left-3`}>
          <ChevronLeft size={20} aria-hidden="true" />
        </button>
      )}
      {!edge.end && (
        <button type="button" onClick={() => move(1)} aria-label={`${label} 다음 카드`} className={`${arrow} -right-3`}>
          <ChevronRight size={20} aria-hidden="true" />
        </button>
      )}
    </div>
  );
}
