// 이동수단 고르기(자차 · 대중교통 · 도보). 추천코스와 나만의 바당길이 함께 씁니다.
import { Bus, Car, Footprints, type LucideIcon } from "lucide-react";
import { chip } from "./ui";
import { TRAVEL_MODES, type TravelMode } from "@/lib/course";
import { TRAVEL_TEXT } from "@/lib/brand";

const ICONS: Record<TravelMode, LucideIcon> = { car: Car, transit: Bus, walk: Footprints };

/** 이동수단 아이콘 (구간 안내 · 합계 칸) */
export function ModeIcon({ mode, size = 15 }: { mode: TravelMode; size?: number }) {
  const Icon = ICONS[mode];
  return <Icon size={size} aria-hidden="true" />;
}

export function TravelModePicker({ mode, onChange }: { mode: TravelMode; onChange: (m: TravelMode) => void }) {
  return (
    <div className="space-y-2" role="group" aria-label={TRAVEL_TEXT.label}>
      <h2 className="text-sm font-bold">{TRAVEL_TEXT.label}</h2>
      <div className="flex flex-wrap gap-2">
        {TRAVEL_MODES.map((m) => (
          <button key={m} type="button" onClick={() => onChange(m)} aria-pressed={mode === m} className={`${chip(mode === m)} inline-flex items-center gap-1`}>
            <ModeIcon mode={m} size={14} />
            {TRAVEL_TEXT.modes[m]}
          </button>
        ))}
      </div>
    </div>
  );
}
