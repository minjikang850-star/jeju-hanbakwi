"use client";

// 메인의 "오늘 제주 일출·일몰" 줄. 오늘의 바당 추천 카드 바로 아래에 붙어 한 상자가 됩니다. 시각은 한국천문연구원 공식 값(서버 GET /coast/sun)만 보여 주고,
// 못 받으면 시각 대신 공식 사이트 링크를 둡니다. 버튼을 누르면 일출·일몰 명소만 거릅니다.
import { ExternalLink, Sunrise, Sunset } from "lucide-react";
import { useSunTimes } from "@/hooks/useSunTimes";
import { PLACE_TEXT } from "@/lib/brand";

export function SunToday({ onPick }: { onPick: (tag: string) => void }) {
  const { times, status } = useSunTimes();
  const items = [
    { spot: "일출" as const, Icon: Sunrise, time: times?.sunrise, tag: "일출" },
    { spot: "일몰" as const, Icon: Sunset, time: times?.sunset, tag: "노을" },
  ];

  return (
    <section aria-label="오늘 제주 일출·일몰" className="border-t border-line bg-primary/5 p-4 md:p-5">
      <div className="grid grid-cols-2 gap-3">
        {items.map(({ spot, Icon, time, tag }) => (
          <button
            key={spot}
            type="button"
            onClick={() => onPick(tag)}
            className="flex items-center gap-3 rounded-card bg-surface px-3 py-3 text-left ring-1 ring-primary/15 hover:bg-primary/10 md:px-4"
          >
            <Icon size={28} className="shrink-0 text-primary" aria-hidden="true" />
            <span>
              <span className="block text-xs font-bold text-primary">
                {PLACE_TEXT.sunTimeLabel[spot]} · {PLACE_TEXT.sunHeading[spot]} 보기
              </span>
              <span className="text-xl font-extrabold text-ink">{status === "ready" && time ? time : "--:--"}</span>
            </span>
          </button>
        ))}
      </div>
      <p className="mt-2 flex flex-wrap items-center gap-x-2 text-xs text-muted" aria-live="polite">
        <span>
          {status === "ready" && times ? `${times.date} · ${PLACE_TEXT.sunSource}` : status === "error" ? PLACE_TEXT.sunError : PLACE_TEXT.sunLoading}
        </span>
        <a
          href={times?.source_url ?? "https://astro.kasi.re.kr/life/pageView/9"}
          target="_blank"
          rel="noopener noreferrer"
          className="inline-flex items-center gap-0.5 font-semibold text-primary hover:underline"
        >
          {PLACE_TEXT.sunLink}
          <ExternalLink size={11} aria-hidden="true" />
        </a>
      </p>
    </section>
  );
}
