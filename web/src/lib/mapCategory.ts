// 나만의 바당길 지도의 점 색. 메인 섹션(물놀이 · 배 타기 …)과 같은 이름으로 나눠, 지도만 보고도 어떤 곳인지 알게 합니다.
// 색 값은 globals.css 의 --color-cat-* 한 곳에만 있고, 여기서는 그 이름(key)만 고릅니다.
import { badgeOf, type CoastPlace } from "./coast";

export const MAP_CATEGORIES = [
  { key: "water", label: "물놀이" },
  { key: "boat", label: "배 타기" },
  { key: "cliff", label: "해안 절경" },
  { key: "port", label: "포구·이야기" },
  { key: "food", label: "맛집" },
  { key: "cafe", label: "카페" },
] as const;

export type MapCategory = (typeof MAP_CATEGORIES)[number]["key"];

/** 장소 → 지도 점 색 이름. 카드 왼쪽 위 이름표(badgeOf)와 같은 기준이라 카드와 지도의 분류가 어긋나지 않습니다. */
export function mapCategoryOf(place: Pick<CoastPlace, "kind" | "tags">): MapCategory {
  const badge = badgeOf(place);
  return MAP_CATEGORIES.find((c) => c.label === badge)?.key ?? "port";
}
