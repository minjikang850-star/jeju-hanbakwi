// 지금 제주 바다 상태(파도 · 수온 · 물때) — 서버 GET /coast/sea 의 모양과 화면에 쓰는 순수 함수.
// 화면 문구는 brand.ts 의 SEA_TEXT 에서 고릅니다. (서버는 단계 코드만 줌)
import { SEA_TEXT } from "./brand";

export type WaveLevel = "calm" | "moderate" | "high" | "rough";
export type WaterFeel = "cold" | "cool" | "warm";

export type SeaTide = { now_m: number; trend: "rising" | "falling"; next_high: string | null; next_low: string | null };

export type SeaArea = {
  area: string;
  wave_height_m: number;
  wave_period_s: number | null;
  wave_level: WaveLevel;
  water_temp_c: number;
  water_feel: WaterFeel;
  tide: SeaTide | null;
};

export type SeaState = { areas: SeaArea[]; updated: string; source: string; source_url: string; tide_url: string };

const LEVEL_ORDER: WaveLevel[] = ["calm", "moderate", "high", "rough"];

/** 1.0, 1.4 → "1.0~1.4" / 같으면 하나만 */
function range(values: number[], digits: number): string {
  const lo = Math.min(...values).toFixed(digits);
  const hi = Math.max(...values).toFixed(digits);
  return lo === hi ? lo : `${lo}~${hi}`;
}

/** 권역 여러 곳을 한 줄로: 파도 "1.0~1.4m" · 수온 "17~20℃" · 가장 거친 곳의 단계 */
export function seaSummary(areas: SeaArea[]) {
  if (areas.length === 0) return null;
  const level = areas.reduce<WaveLevel>(
    (worst, a) => (LEVEL_ORDER.indexOf(a.wave_level) > LEVEL_ORDER.indexOf(worst) ? a.wave_level : worst),
    "calm",
  );
  return {
    wave: `${range(areas.map((a) => a.wave_height_m), 1)}m`,
    temp: `${range(areas.map((a) => a.water_temp_c), 0)}℃`,
    level,
  };
}

/** 장소의 권역 바다. 없으면 null (그 권역만 못 받았을 때) */
export function seaOfArea(state: SeaState | null, area: string): SeaArea | null {
  return state?.areas.find((a) => a.area === area) ?? null;
}

/** 물때 한 줄: "물 들어오는 중 · 만조 20:00 · 간조 02:00" */
export function tideLine(tide: SeaTide | null): string {
  if (!tide) return SEA_TEXT.tideUnknown;
  const parts: string[] = [SEA_TEXT.tideTrend[tide.trend]];
  if (tide.next_high) parts.push(`${SEA_TEXT.high} ${tide.next_high}`);
  if (tide.next_low) parts.push(`${SEA_TEXT.low} ${tide.next_low}`);
  return parts.join(" · ");
}

/** "2026-12-07T14:00" → "14:00" */
export function updatedTime(updated: string): string {
  return updated.slice(11, 16);
}

/** 바다 정보가 의미 있는 장소인가 (맛집 · 카페는 숨김) */
export function showsSea(kind: string): boolean {
  return kind !== "맛집";
}
