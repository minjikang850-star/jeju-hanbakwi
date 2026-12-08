// 장소 한 곳의 상세 화면(/coast/[id])에서 쓰는 순수 함수.
import type { CoastPlace } from "./coast";
import { distanceKm } from "./course";

/** 일출·일몰 명소. 해시태그 "일출" 이 있으면 일출 명소, "노을" 이 있으면 일몰 명소입니다. (둘 다일 수 있음) */
export type SunSpot = "일출" | "일몰";

export function sunSpots(place: Pick<CoastPlace, "tags">): SunSpot[] {
  const spots: SunSpot[] = [];
  if (place.tags.includes("일출")) spots.push("일출");
  if (place.tags.includes("노을")) spots.push("일몰");
  return spots;
}

/** 서버 GET /coast/sun 의 응답 (docs/api.md) */
export type SunTimes = {
  date: string;
  location: string;
  sunrise: string;
  sunset: string;
  source: string;
  source_url: string;
};

/** 서버 GET /coast/{id}/info 의 응답 (docs/api.md). 값은 한국관광공사 공식 글 그대로, 없으면 null
 *  기본 정보 표에 보여 줄 칸만 적습니다. 서버가 주는 access(길·출입구) · transit(대중교통)은 글이 길어 표에서 뺐습니다. */
export const TRAVEL_FIELD_KEYS = [
  "hours",
  "closed",
  "fee",
  "parking",
  "restroom",
  "shower",
  "pet",
  "stroller",
  "wheelchair",
  "family",
  "contact",
] as const;
export type TravelFieldKey = (typeof TRAVEL_FIELD_KEYS)[number];
export type TravelInfo = {
  place_id: number;
  status: "official" | "shops" | "none";
  official_title: string | null;
  fields: Record<TravelFieldKey, string | null>;
  source: string;
  updated: string | null;
};

export type Nearby = { place: CoastPlace; km: number };

/** 가까운 곳: 자기 자신을 빼고 직선거리가 가까운 순서로 limit 곳. */
export function nearbyPlaces(all: CoastPlace[], place: CoastPlace, limit = 4): Nearby[] {
  return all
    .filter((p) => p.id !== place.id)
    .map((p) => ({ place: p, km: distanceKm(place, p) }))
    .sort((a, b) => a.km - b.km || a.place.id - b.place.id)
    .slice(0, limit);
}

/** 카카오맵 링크 (앱·키 없이 여는 공개 주소). 지도에서 보기 / 여기까지 길찾기 */
const point = (p: CoastPlace) => `${encodeURIComponent(p.title)},${p.lat},${p.lng}`;
export const kakaoMapUrl = (p: CoastPlace) => `https://map.kakao.com/link/map/${point(p)}`;
export const kakaoDirectionsUrl = (p: CoastPlace) => `https://map.kakao.com/link/to/${point(p)}`;
