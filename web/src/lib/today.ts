// 오늘의 바당 추천 (docs/api.md 의 GET /coast/today) 모양과 작은 계산. 화면 없이 테스트하려고 순수 함수로 둡니다.
import { fromApiCoast, type ApiCoastPlace, type CoastPlace } from "./coast";

export type TodayThemeKey = "shelter" | "night" | "sunrise" | "sunset" | "swim" | "boat" | "walk" | "scenic";

export type TodayWeather = { summary: string; temp: number; wind: number; rain: boolean; source: string; source_url: string };

/** 섬 둘레 파도 (기상청 해수욕장 관측, 못 받으면 null) */
export type TodayWave = { min_m: number; max_m: number; level: "calm" | "moderate" | "high" | "rough" };

export type ApiTodayPick = {
  date: string;
  season: string;
  time_label: string;
  situation: string;
  weather: TodayWeather | null;
  wave?: TodayWave | null; // 예전 서버에는 없음
  theme: { key: TodayThemeKey; title: string; reason: string; tag: string };
  places: ApiCoastPlace[];
  sources: string[];
};

export type TodayPick = Omit<ApiTodayPick, "places"> & { places: CoastPlace[] };

export function fromApiToday(data: ApiTodayPick): TodayPick {
  return { ...data, places: data.places.map(fromApiCoast) };
}

/** 지금 상황을 작은 칩으로: ["겨울 낮", "이슬비 20℃", "바람 6.4m/s", "파도 1.0~1.6m"] (못 받은 값은 빼고) */
export function situationChips(pick: Pick<TodayPick, "season" | "time_label" | "weather" | "wave">): string[] {
  const chips = [`${pick.season} ${pick.time_label}`];
  if (pick.weather) {
    chips.push(`${pick.weather.summary} ${pick.weather.temp}℃`, `바람 ${pick.weather.wind}m/s`);
  }
  if (pick.wave) {
    const [lo, hi] = [pick.wave.min_m.toFixed(1), pick.wave.max_m.toFixed(1)];
    chips.push(`파도 ${lo === hi ? lo : `${lo}~${hi}`}m`);
  }
  return chips;
}

/** 바다 사진으로 볼 곳 (맛집이 아닌 해변 · 해안 명소 · 포구) */
export function isSeaPhoto(p: CoastPlace): boolean {
  return Boolean(p.image) && p.kind !== "맛집";
}

/**
 * 메인 카드에 깔 사진 한 장 — 추천 장소 안에서만 고릅니다.
 * 추천에 바다가 있으면 그 바다 사진, 없으면(비 오는 날 가게만) 사진 있는 추천 장소 중 첫 곳, 하나도 없으면 null (대체 색)
 */
export function coverOf(pick: Pick<TodayPick, "places">): CoastPlace | null {
  return pick.places.find(isSeaPhoto) ?? pick.places.find((p) => p.image) ?? null;
}
