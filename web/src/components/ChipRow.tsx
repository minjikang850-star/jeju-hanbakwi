"use client";

// 가로로 넘기는 해시태그(칩) 줄. 손가락으로 밀거나, 양 끝의 ◀ ▶ 버튼으로 넘깁니다.
// 칩이 화면보다 길면 잘려 보이기만 하고 마우스로는 넘길 수 없던 문제를 버튼으로 풉니다.
import { ChevronLeft, ChevronRight } from "lucide-react";
import { useScrollEdges } from "@/hooks/useScrollEdges";

export function ChipRow({ label, children }: { label: string; children: React.ReactNode }) {
  const { ref, edge, update, move } = useScrollEdges<HTMLDivElement>(children);
  // 버튼 뒤를 바탕색으로 흐리게 덮어, 칩이 더 이어진다는 걸 보여 줍니다.
  const arrow =
    "absolute top-1/2 z-10 flex size-8 -translate-y-1/2 items-center justify-center rounded-full border border-line bg-surface text-ink shadow-md hover:bg-sand";

  return (
    <div className="relative">
      <div ref={ref} onScroll={update} role="group" aria-label={label} className="no-scrollbar -mx-4 flex gap-2 overflow-x-auto px-4 py-1">
        {children}
      </div>
      {!edge.start && (
        <>
          <span className="pointer-events-none absolute inset-y-0 -left-4 w-12 bg-gradient-to-r from-sand to-transparent" aria-hidden="true" />
          <button type="button" onClick={() => move(-1)} aria-label={`${label} 앞으로`} className={`${arrow} -left-2`}>
            <ChevronLeft size={16} aria-hidden="true" />
          </button>
        </>
      )}
      {!edge.end && (
        <>
          <span className="pointer-events-none absolute inset-y-0 -right-4 w-12 bg-gradient-to-l from-sand to-transparent" aria-hidden="true" />
          <button type="button" onClick={() => move(1)} aria-label={`${label} 더 보기`} className={`${arrow} -right-2`}>
            <ChevronRight size={16} aria-hidden="true" />
          </button>
        </>
      )}
    </div>
  );
}
