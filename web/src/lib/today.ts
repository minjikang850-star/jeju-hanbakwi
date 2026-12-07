// 오늘의 바당 추천 (docs/api.md 의 GET /coast/today) 모양과 작은 계산. 화면 없이 테스트하려고 순수 함수로 둡니다.
import { fromApiCoast, type ApiCoastPlace, type CoastPlace } from "./coast";

export type TodayThemeKey = "shelter" | "night" | "sunrise" | "sunset" | "swim" | "boat" | "walk" | "scenic";

export type TodayWeather = { summary: string; temp: number; wind: number; rain: boolean; source: string; source_url: string };

export type ApiTodayPick = {
  date: string;
  season: string;
  time_label: string;
  situation: string;
  weather: TodayWeather | null;
  theme: { key: TodayThemeKey; title: string; reason: string; tag: string };
  places: ApiCoastPlace[];
  sources: string[];
};

export type TodayPick = Omit<ApiTodayPick, "places"> & { places: CoastPlace[] };

export function fromApiToday(data: ApiTodayPick): TodayPick {
  return { ...data, places: data.places.map(fromApiCoast) };
}

/** 지금 상황을 작은 칩으로: ["겨울 낮", "이슬비 20℃", "바람 6.4m/s"] (날씨를 못 받으면 앞의 하나만) */
export function situationChips(pick: Pick<TodayPick, "season" | "time_label" | "weather">): string[] {
  const chips = [`${pick.season} ${pick.time_label}`];
  if (pick.weather) {
    chips.push(`${pick.weather.summary} ${pick.weather.temp}℃`, `바람 ${pick.weather.wind}m/s`);
  }
  return chips;
}

/**
 * 메인 카드에 깔 바다 사진 한 장.
 * 1) 추천 장소 중 바다 사진(맛집이 아닌 곳) → 2) 비 오는 날처럼 추천이 모두 가게면, 전체 장소의 바다 사진 중 날짜로 돌려 한 장
 * → 3) 사진 있는 추천 장소 → 4) 없으면 null (대체 색)
 */
export function coverOf(pick: Pick<TodayPick, "places" | "date">, all: CoastPlace[] = []): CoastPlace | null {
  const isSea = (p: CoastPlace) => Boolean(p.image) && p.kind !== "맛집";
  const fromPicks = pick.places.find(isSea);
  if (fromPicks) return fromPicks;
  const seas = all.filter(isSea);
  if (seas.length > 0) {
    const day = Math.floor(Date.parse(pick.date) / 86_400_000) || 0;
    return seas[day % seas.length];
  }
  return pick.places.find((p) => p.image) ?? null;
}
