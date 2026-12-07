// 장소 상세의 "그 권역 바다 지금" 상자: 파도 · 수온 · 물때. 값은 서버(GET /coast/sea) 예측값만 씁니다.
// 맛집이거나 값을 받지 못하면 보이지 않습니다. (물때는 추정이라 공식 링크를 함께)
import { ArrowUpDown, ExternalLink, Thermometer, Waves } from "lucide-react";
import { SeaLevel } from "@/components/SeaLevel";
import { SEA_TEXT } from "@/lib/brand";
import { seaOfArea, showsSea, tideLine, updatedTime, type SeaState } from "@/lib/sea";

type Props = { kind: string; area: string; sea: SeaState | null };

export function PlaceSeaInfo({ kind, area, sea }: Props) {
  const here = showsSea(kind) ? seaOfArea(sea, area) : null;
  if (!sea || !here) return null;

  return (
    <div className="rounded-card border border-line bg-surface p-4">
      <p className="text-xs font-bold text-primary">{SEA_TEXT.placeHeading(area)}</p>
      <ul className="mt-2 grid gap-2 sm:grid-cols-3">
        <li className="flex items-center gap-2 rounded-card bg-primary/5 px-3 py-2">
          <Waves size={22} className="shrink-0 text-primary" aria-hidden="true" />
          <span className="text-sm text-ink">
            {SEA_TEXT.wave} <strong className="text-lg font-extrabold">{here.wave_height_m.toFixed(1)}m</strong>{" "}
            <SeaLevel level={here.wave_level} />
          </span>
        </li>
        <li className="flex items-center gap-2 rounded-card bg-primary/5 px-3 py-2">
          <Thermometer size={22} className="shrink-0 text-primary" aria-hidden="true" />
          <span className="text-sm text-ink">
            {SEA_TEXT.temp} <strong className="text-lg font-extrabold">{here.water_temp_c.toFixed(1)}℃</strong>{" "}
            {SEA_TEXT.feel[here.water_feel]}
          </span>
        </li>
        <li className="flex items-center gap-2 rounded-card bg-primary/5 px-3 py-2">
          <ArrowUpDown size={22} className="shrink-0 text-primary" aria-hidden="true" />
          <span className="text-sm text-ink">{tideLine(here.tide)}</span>
        </li>
      </ul>
      <p className="mt-2 text-sm text-ink">{SEA_TEXT.levelTip[here.wave_level]}</p>
      <p className="mt-1 flex flex-wrap items-center gap-x-2 text-xs text-muted">
        <span>{SEA_TEXT.source(updatedTime(sea.updated), sea.source)}</span>
        <a
          href={sea.tide_url}
          target="_blank"
          rel="noopener noreferrer"
          className="inline-flex items-center gap-0.5 font-semibold text-secondary hover:underline"
        >
          {SEA_TEXT.tideLink}
          <ExternalLink size={11} aria-hidden="true" />
        </a>
      </p>
    </div>
  );
}
