// 코스를 시간 순서대로 세로 줄에 늘어놓습니다. 번호는 지도 핀 번호와 같습니다.
// 카드를 누르면 장소 정보(/coast/번호)로, 왼쪽 번호를 누르면 지도가 그 장소로 옮겨 갑니다.
// 장소 사이에는 "① → ② 차로(대중교통으로·걸어서) 약 N분 · 거리 · 떠나는 시각 → 닿는 시각" 과 길찾기 링크를 둡니다.
import Link from "next/link";
import { ArrowRight, ChevronRight, ExternalLink, MapPin } from "lucide-react";
import { ModeIcon } from "./TravelModePicker";
import { COURSE_TEXT, TRAVEL_TEXT } from "@/lib/brand";
import { kakaoRouteUrl, type CourseLeg, type CourseStop, type TravelMode } from "@/lib/course";
import { PlaceGuideNotes } from "./PlaceGuideNotes";

type Props = {
  stops: CourseStop[];
  legs: CourseLeg[];
  road: boolean; // true 면 실제 도로 거리, false 면 직선 어림
  mode: TravelMode; // 이동수단 (구간 안내 글과 아이콘)
  active: number | null;
  onSelect: (index: number) => void;
};

// 구경은 deep ocean(primary), 식사는 jeju stone(secondary) 으로 구분합니다. (지도 핀 색과 같음)
const isMeal = (label: string) => label === "점심" || label === "저녁";

export function CourseTimeline({ stops, legs, road, mode, active, onSelect }: Props) {
  return (
    <ol>
      {stops.map((s, i) => {
        const meal = isMeal(s.label);
        const selected = active === i;
        const leg = legs[i]; // i 번째 장소에서 떠나는 구간 (마지막 장소는 없음)
        return (
          <li key={s.place.id} className="grid grid-cols-[3.5rem_1fr] gap-3">
            <div className="flex flex-col items-center">
              <span className="text-sm font-bold">{s.time}</span>
              {/* 번호: 누르면 지도가 이 장소로 옮겨 갑니다. (카드는 장소 정보로 가서 지도 고르기를 여기로 옮김) */}
              <button
                type="button"
                onClick={() => onSelect(i)}
                aria-pressed={selected}
                aria-label={COURSE_TEXT.showOnMap(i + 1, s.place.title)}
                title={COURSE_TEXT.showOnMap(i + 1, s.place.title)}
                className={`mt-1 flex size-7 items-center justify-center rounded-pill text-xs font-extrabold text-white ring-offset-2 hover:ring-2 hover:ring-ink/30 ${
                  selected ? "bg-ink" : meal ? "bg-secondary" : "bg-primary"
                }`}
              >
                {i + 1}
              </button>
              {leg && <span className="w-px flex-1 bg-line" aria-hidden="true" />}
            </div>

            <div className="pb-2">
              {/* 카드 전체를 누르면 장소 정보로 갑니다. (뒤로 가기로 같은 코스에 돌아옴 — 조건이 주소에 있어서) */}
              <Link
                href={`/coast/${s.place.id}`}
                className={`group block w-full rounded-card border bg-surface p-4 text-left transition ${
                  selected ? "border-ink ring-2 ring-ink/20" : "border-line hover:border-secondary"
                }`}
              >
                <span className="flex items-center gap-2">
                  <span className={`rounded-pill px-2.5 py-0.5 text-xs font-bold text-white ${meal ? "bg-secondary" : "bg-primary"}`}>
                    {s.label}
                  </span>
                  <span className="text-xs text-muted">{s.minutes}분 머무르기</span>
                </span>
                <span className="mt-2 block font-bold">{s.place.title}</span>
                <span className="mt-1 block text-sm text-muted">{s.place.one_liner}</span>
                <span className="mt-2 flex items-center gap-1 text-xs text-muted">
                  <MapPin size={13} aria-hidden="true" />
                  {s.place.address}
                </span>
                <span className="mt-2 inline-flex items-center gap-0.5 text-xs font-semibold text-secondary group-hover:underline">
                  {COURSE_TEXT.placeInfo}
                  <ChevronRight size={13} aria-hidden="true" />
                </span>
              </Link>
              {/* 링크 안에 다른 링크를 넣을 수 없어서 카드 바로 아래에 둡니다. */}
              <div className="mt-2 empty:hidden">
                <PlaceGuideNotes place={s.place} />
              </div>

              {leg && <LegRow leg={leg} road={road} mode={mode} />}
            </div>
          </li>
        );
      })}
    </ol>
  );
}

function LegRow({ leg, road, mode }: { leg: CourseLeg; road: boolean; mode: TravelMode }) {
  return (
    <div className="my-2 flex flex-wrap items-center gap-x-3 gap-y-1 rounded-card bg-sand px-3 py-2.5 text-xs">
      <span className="flex items-center gap-1.5 font-bold text-ink">
        <ModeIcon mode={mode} />
        {leg.fromNo}
        <ArrowRight size={12} aria-hidden="true" />
        {leg.toNo} · {TRAVEL_TEXT.move[mode]} 약 {leg.minutes}분
      </span>
      <span className="text-muted">{road ? `도로 ${leg.km}km` : `직선 ${leg.km}km (어림)`}</span>
      <span className="text-muted">
        {leg.depart} 출발 → {leg.arrive} 도착
      </span>
      <a
        href={kakaoRouteUrl(leg.from, leg.to)}
        target="_blank"
        rel="noopener noreferrer"
        className="ml-auto inline-flex items-center gap-0.5 font-semibold text-secondary hover:underline"
      >
        길찾기
        <ExternalLink size={12} aria-hidden="true" />
      </a>
    </div>
  );
}
