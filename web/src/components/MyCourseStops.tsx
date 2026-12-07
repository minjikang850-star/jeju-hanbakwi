// 나만의 바당길에 넣은 곳을 순서대로 늘어놓습니다. 장소마다 앞으로·뒤로·빼기 버튼,
// 장소 사이에는 "(이동수단 아이콘) 약 N분 · 거리 · 길찾기" 를 둡니다. 번호는 지도 핀 번호와 같습니다.
import { ArrowDown, ArrowUp, ExternalLink, X } from "lucide-react";
import { ModeIcon } from "./TravelModePicker";
import { kakaoRouteUrl, type CourseLeg, type CourseStop, type TravelMode } from "@/lib/course";
import { MY_COURSE_TEXT } from "@/lib/brand";
import { STAY_CHOICES } from "@/lib/myCourse";

type Props = {
  stops: CourseStop[];
  legs: CourseLeg[];
  road: boolean;
  mode: TravelMode; // 이동수단 (구간 아이콘)
  active: number | null; // 고른 장소 번호(id)
  onSelect: (id: number) => void;
  onMove: (index: number, dir: -1 | 1) => void;
  onRemove: (id: number) => void;
  onStay: (id: number, minutes: number) => void; // 머무는 시간 바꾸기
};

const iconBtn =
  "flex size-8 items-center justify-center rounded-pill border border-line bg-surface text-ink hover:bg-sand disabled:cursor-not-allowed disabled:opacity-30";

export function MyCourseStops({ stops, legs, road, mode, active, onSelect, onMove, onRemove, onStay }: Props) {
  return (
    <ol className="space-y-0">
      {stops.map((s, i) => {
        const meal = s.place.kind === "맛집";
        const selected = active === s.place.id;
        const leg = legs[i];
        return (
          <li key={s.place.id}>
            <div className={`flex items-center gap-3 rounded-card border bg-surface p-3 ${selected ? "border-ink ring-2 ring-ink/20" : "border-line"}`}>
              <span
                className={`flex size-7 shrink-0 items-center justify-center rounded-pill text-xs font-extrabold text-white ${meal ? "bg-secondary" : "bg-primary"}`}
                aria-hidden="true"
              >
                {i + 1}
              </span>
              {/* 이름을 누르면 지도가 그곳으로 옮겨 갑니다. */}
              <button type="button" onClick={() => onSelect(s.place.id)} className="min-w-0 flex-1 text-left">
                <span className="block truncate font-bold">{s.place.title}</span>
                <span className="block text-xs text-muted">
                  {s.time} 도착 · {s.place.kind}
                </span>
              </button>
              {/* 머무는 시간: 바꾸면 뒤 장소들의 도착 시각이 함께 바뀝니다 */}
              <select
                value={s.minutes}
                onChange={(e) => onStay(s.place.id, Number(e.target.value))}
                aria-label={MY_COURSE_TEXT.stayLabel(s.place.title)}
                className="shrink-0 rounded-pill border border-line bg-surface px-2 py-1 text-xs font-semibold"
              >
                {[...new Set([...STAY_CHOICES, s.minutes])]
                  .sort((a, b) => a - b)
                  .map((m) => (
                    <option key={m} value={m}>
                      {MY_COURSE_TEXT.stayUnit(m)}
                    </option>
                  ))}
              </select>
              <div className="flex shrink-0 gap-1">
                <button type="button" onClick={() => onMove(i, -1)} disabled={i === 0} className={iconBtn} aria-label={`${s.place.title} ${MY_COURSE_TEXT.up}`}>
                  <ArrowUp size={15} aria-hidden="true" />
                </button>
                <button
                  type="button"
                  onClick={() => onMove(i, 1)}
                  disabled={i === stops.length - 1}
                  className={iconBtn}
                  aria-label={`${s.place.title} ${MY_COURSE_TEXT.down}`}
                >
                  <ArrowDown size={15} aria-hidden="true" />
                </button>
                <button type="button" onClick={() => onRemove(s.place.id)} className={iconBtn} aria-label={`${s.place.title} ${MY_COURSE_TEXT.remove}`}>
                  <X size={15} aria-hidden="true" />
                </button>
              </div>
            </div>
            {leg && (
              <div className="my-1.5 ml-3 flex flex-wrap items-center gap-x-3 gap-y-1 border-l-2 border-dashed border-line py-1.5 pl-5 text-xs">
                <span className="flex items-center gap-1 font-bold">
                  <ModeIcon mode={mode} size={14} />약 {leg.minutes}분
                </span>
                <span className="text-muted">{road ? `도로 ${leg.km}km` : `직선 ${leg.km}km (어림)`}</span>
                <a
                  href={kakaoRouteUrl(leg.from, leg.to)}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="inline-flex items-center gap-0.5 font-semibold text-secondary hover:underline"
                >
                  길찾기
                  <ExternalLink size={12} aria-hidden="true" />
                </a>
              </div>
            )}
          </li>
        );
      })}
    </ol>
  );
}
