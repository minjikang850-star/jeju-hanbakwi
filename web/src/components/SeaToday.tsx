"use client";

// 메인 "오늘의 제주" 상자 맨 아래의 "지금 제주 바다" 줄. 권역 4곳의 파도 · 수온을 한눈에 보여 줍니다.
// 값은 서버(GET /coast/sea)가 받아 온 예측값만 쓰고, 못 받으면 칸을 통째로 숨깁니다. (지어낸 값을 보이지 않게)
import { ExternalLink, Waves } from "lucide-react";
import { SeaLevel } from "@/components/SeaLevel";
import { useSeaState } from "@/hooks/useSeaState";
import { SEA_TEXT } from "@/lib/brand";
import { seaSummary, updatedTime } from "@/lib/sea";

export function SeaToday() {
  const { sea, status } = useSeaState();
  const summary = sea ? seaSummary(sea.areas) : null;
  if (status === "error" || (status === "ready" && !summary)) return null;

  return (
    <section aria-label={SEA_TEXT.heading} className="border-t border-line bg-primary/5 px-4 pb-4 md:px-5 md:pb-5">
      <div className="flex flex-wrap items-center gap-x-3 gap-y-1 pt-3">
        <Waves size={20} className="shrink-0 text-primary" aria-hidden="true" />
        <h3 className="text-sm font-extrabold text-primary">{SEA_TEXT.heading}</h3>
        {summary ? (
          <p className="text-sm text-ink">
            {SEA_TEXT.wave} <strong>{summary.wave}</strong> · {SEA_TEXT.temp} <strong>{summary.temp}</strong>
          </p>
        ) : (
          <p className="text-xs text-muted" aria-live="polite">
            {SEA_TEXT.loading}
          </p>
        )}
      </div>
      {sea && summary && (
        <>
          <ul className="mt-2 grid grid-cols-2 gap-2 md:grid-cols-4">
            {sea.areas.map((a) => (
              <li key={a.area} className="rounded-card bg-surface px-3 py-2 ring-1 ring-primary/15">
                <p className="flex items-center justify-between gap-2 text-xs font-bold text-muted">
                  {a.area}
                  <SeaLevel level={a.wave_level} />
                </p>
                <p className="mt-0.5 text-sm text-ink">
                  <strong>{a.wave_height_m.toFixed(1)}m</strong> · {Math.round(a.water_temp_c)}℃
                </p>
              </li>
            ))}
          </ul>
          <p className="mt-2 text-xs text-ink">{SEA_TEXT.levelTip[summary.level]}</p>
          <p className="mt-1 flex flex-wrap items-center gap-x-2 text-xs text-muted">
            <span>{SEA_TEXT.source(updatedTime(sea.updated))}</span>
            <a
              href={sea.tide_url}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex items-center gap-0.5 font-semibold text-primary hover:underline"
            >
              {SEA_TEXT.tideLink}
              <ExternalLink size={11} aria-hidden="true" />
            </a>
          </p>
        </>
      )}
    </section>
  );
}
