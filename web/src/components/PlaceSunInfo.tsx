// 일출·일몰 명소의 "오늘 공식 시각" 상자. 시각은 서버(GET /coast/sun)가 한국천문연구원에서 받아 온 값만 씁니다.
// 받지 못하면 시각을 지어내지 않고 공식 사이트 링크로 안내합니다.
import { ExternalLink, Sunrise, Sunset } from "lucide-react";
import type { SunSpot, SunTimes } from "@/lib/place";
import { PLACE_TEXT } from "@/lib/brand";

type Props = { spots: SunSpot[]; times: SunTimes | null; status: "idle" | "loading" | "ready" | "error" };

export function PlaceSunInfo({ spots, times, status }: Props) {
  if (spots.length === 0) return null;
  const source = times?.source_url ?? "https://astro.kasi.re.kr/life/pageView/9";

  return (
    <div className="rounded-card border border-line bg-surface p-4">
      <ul className="grid gap-3 sm:grid-cols-2">
        {spots.map((spot) => {
          const Icon = spot === "일출" ? Sunrise : Sunset;
          const time = spot === "일출" ? times?.sunrise : times?.sunset;
          return (
            <li key={spot} className="flex items-center gap-3 rounded-card bg-primary/10 px-4 py-3">
              <Icon size={28} className="shrink-0 text-primary-dark" aria-hidden="true" />
              <div>
                <p className="text-xs font-bold text-primary-dark">{PLACE_TEXT.sunHeading[spot]}</p>
                <p className="text-sm text-ink">
                  {PLACE_TEXT.sunTimeLabel[spot]}{" "}
                  <strong className="text-xl font-extrabold">{status === "ready" && time ? time : "--:--"}</strong>
                </p>
              </div>
            </li>
          );
        })}
      </ul>
      <p className="mt-3 text-xs text-muted" aria-live="polite">
        {status === "ready" && times ? `${times.date} · ${PLACE_TEXT.sunSource}` : status === "error" ? PLACE_TEXT.sunError : PLACE_TEXT.sunLoading}
      </p>
      <a
        href={source}
        target="_blank"
        rel="noopener noreferrer"
        className="mt-1 inline-flex items-center gap-0.5 text-xs font-semibold text-secondary hover:underline"
      >
        {PLACE_TEXT.sunLink}
        <ExternalLink size={11} aria-hidden="true" />
      </a>
    </div>
  );
}
