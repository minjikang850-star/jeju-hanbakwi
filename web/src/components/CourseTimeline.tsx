// 코스를 시간 순서대로 세로 줄에 늘어놓습니다. 장소 사이에는 이동 시간과 거리를 적습니다.
import { Car, MapPin } from "lucide-react";
import type { CourseStop } from "@/lib/course";

// 식사는 주황, 구경은 바다 틸로 구분합니다.
const isMeal = (label: string) => label === "점심" || label === "저녁";

export function CourseTimeline({ stops }: { stops: CourseStop[] }) {
  return (
    <ol className="space-y-0">
      {stops.map((s, i) => (
        <li key={s.place.id} className="grid grid-cols-[3.5rem_1fr] gap-3">
          <div className="flex flex-col items-center">
            <span className="text-sm font-bold">{s.time}</span>
            <span className={`mt-1 size-3 rounded-pill ${isMeal(s.label) ? "bg-primary" : "bg-secondary"}`} aria-hidden="true" />
            {i < stops.length - 1 && <span className="w-px flex-1 bg-line" aria-hidden="true" />}
          </div>

          <div className="pb-2">
            <article className="rounded-card border border-line bg-surface p-4">
              <div className="flex items-center gap-2">
                <span
                  className={`rounded-pill px-2.5 py-0.5 text-xs font-bold text-white ${isMeal(s.label) ? "bg-primary" : "bg-secondary"}`}
                >
                  {s.label}
                </span>
                <span className="text-xs text-muted">{s.minutes}분 머무르기</span>
              </div>
              <h3 className="mt-2 font-bold">{s.place.title}</h3>
              <p className="mt-1 text-sm text-muted">{s.place.one_liner}</p>
              <p className="mt-2 flex items-center gap-1 text-xs text-muted">
                <MapPin size={13} aria-hidden="true" />
                {s.place.address}
              </p>
            </article>

            {s.next && (
              <p className="flex items-center gap-1.5 py-3 pl-1 text-xs text-muted">
                <Car size={14} aria-hidden="true" />
                차로 약 {s.next.minutes}분 · 직선 {s.next.km}km
              </p>
            )}
          </div>
        </li>
      ))}
    </ol>
  );
}
