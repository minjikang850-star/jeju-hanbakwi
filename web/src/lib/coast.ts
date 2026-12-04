// 해안 명소·포구 데이터 모양과 거르는 순수 함수.
// 화면은 서버(GET /coast)에서 받습니다 → lib/api.ts 의 fetchCoastPlaces.
// coast-sample.json 은 DB 시드(supabase/seed_coast.sql)의 원본이라 남겨 두고, 테스트에서 값을 검사합니다.
import samples from "./coast-sample.json";

export const COAST_KINDS = ["해변", "해안 명소", "포구", "맛집"] as const;
export type CoastKind = (typeof COAST_KINDS)[number];

/**
 * 메인 아래 섹션(사용자가 "무엇을 하러 가는 곳인지"로 나눈 것). 데이터의 kind 는 그대로 두고 화면에서만 다시 묶습니다.
 * 이름은 brand.ts 의 COAST_TEXT.sections 에 있습니다.
 */
export const COAST_SECTIONS = ["물놀이", "배 타기", "해안 절경", "포구·이야기", "맛집"] as const;
export type CoastSection = (typeof COAST_SECTIONS)[number];

// 비짓제주와 같은 네 권역으로 나눕니다.
export const COAST_AREAS = ["제주시", "동부", "서귀포시", "서부"] as const;
export type CoastArea = (typeof COAST_AREAS)[number];

export type CoastPlace = {
  id: number;
  title: string;
  kind: CoastKind;
  area: CoastArea;
  address: string;
  lat: number;
  lng: number;
  one_liner: string;
  tags: string[];
  /** 사진. 저작권 걱정 없는 사진(CC0·퍼블릭 도메인)이나 공공누리 제1유형 사진을 찾은 곳만 있고, 없으면 카드가 대체 그림을 그립니다. */
  image?: CoastImage;
};

/** 사진 주소와 출처. 출처는 의무가 아니어도 화면에 적어 두어야 나중에 확인할 수 있습니다. */
export type CoastImage = { src: string; author: string; license: string; page: string };

/** 고른 조건. null(검색어는 빈 글자)이면 "전체" 입니다. */
export type CoastFilter = { area: CoastArea | null; tag: string | null; query?: string };

/** 시드 원본 JSON. 화면에서는 쓰지 않고 테스트에서만 읽습니다. */
export function loadCoastPlaces(): CoastPlace[] {
  return samples as CoastPlace[];
}

/** 서버가 돌려주는 한 곳의 모양 (docs/api.md 의 CoastPlace). 사진은 세 칸으로 나뉘어 옵니다. */
export type ApiCoastPlace = Omit<CoastPlace, "image"> & {
  image_url: string | null;
  image_credit: string | null; // "지은이 · 라이선스"
  image_source_url: string | null;
};

/** 서버 모양 → 화면 모양. 사진 출처 "지은이 · 라이선스" 를 다시 둘로 나눕니다. */
export function fromApiCoast(p: ApiCoastPlace): CoastPlace {
  const { image_url, image_credit, image_source_url, ...rest } = p;
  if (!image_url) return rest;
  const credit = image_credit ?? "";
  const cut = credit.lastIndexOf(" · ");
  return {
    ...rest,
    image: {
      src: image_url,
      author: cut < 0 ? credit : credit.slice(0, cut),
      license: cut < 0 ? "" : credit.slice(cut + 3),
      page: image_source_url ?? "",
    },
  };
}

/** 테마 배너 하나가 해시태그 여러 개를 묶을 때 (포구와 바다 밥상 = #포구 #맛집 #카페). 데이터에는 낱개 태그만 붙입니다. */
export const TAG_GROUPS: Record<string, string[]> = { "포구·맛집": ["포구", "맛집", "카페"] };
export const tagsOf = (tag: string): string[] => TAG_GROUPS[tag] ?? [tag];
/** 화면에 보일 해시태그 글자 (#포구 #맛집 #카페) */
export const tagLabel = (tag: string): string => tagsOf(tag).map((t) => `#${t}`).join(" ");

/** 권역·해시태그·검색어 조건을 모두 만족하는 곳만 남깁니다. */
export function filterCoast(places: CoastPlace[], filter: CoastFilter): CoastPlace[] {
  // 띄어쓰기는 matchesQuery 가 낱말을 나누는 데 쓰므로 여기서 지우지 않습니다.
  const q = (filter.query ?? "").trim();
  return places.filter(
    (p) =>
      (filter.area === null || p.area === filter.area) &&
      (filter.tag === null || tagsOf(filter.tag).some((t) => p.tags.includes(t))) &&
      (q === "" || matchesQuery(p, q)),
  );
}

// 대소문자와 띄어쓰기 차이로 못 찾는 일이 없게 맞춥니다.
function normalize(text: string) {
  return text.toLowerCase().replace(/\s+/g, "");
}

/**
 * 검색어를 띄어쓰기로 나눠, 낱말마다 이름·주소·소개·태그·종류·권역 중 어딘가에 있으면 맞는 곳입니다.
 * 예: "월정리 해변" → "월정리"(이름) 와 "해변"(종류) 이 모두 있어야 함. 낱말 앞의 # 은 무시합니다.
 */
export function matchesQuery(place: CoastPlace, query: string): boolean {
  const words = query.split(/\s+/).map((w) => normalize(w).replace(/^#/, "")).filter(Boolean);
  const haystack = [place.title, place.address, place.one_liner, place.kind, place.area, ...place.tags].map(normalize);
  return words.every((w) => haystack.some((text) => text.includes(w)));
}

/** 권역 카드의 대표 사진: 권역마다 사진이 있는 첫 번째 곳. 사진이 하나도 없으면 null 이라 대체 그림을 씁니다. */
export function areaCovers(places: CoastPlace[]): Record<CoastArea, CoastPlace | null> {
  const covers: Record<CoastArea, CoastPlace | null> = { 제주시: null, 동부: null, 서귀포시: null, 서부: null };
  for (const p of places) if (p.image && covers[p.area] === null) covers[p.area] = p;
  return covers;
}

/**
 * 이 장소가 들어갈 섹션. 이름표 대신 테마 태그로 정해서, 장소가 늘어도 규칙을 고칠 일이 적습니다.
 * - 물놀이: #물가 체험 (해수욕장 · 카약 · 스노클링)
 * - 배 타기: 배·물 체험이면서 포구 먹거리가 없는 곳 (잠수함 · 유람선 · 요트 · 여객선)
 * - 해안 절경: 해안 명소 중 #지질·풍경 (절벽 · 오름 · 해안도로)
 * - 포구·이야기: 나머지 (포구 · 항구, 해녀 · 생태 이야기가 있는 곳)
 */
export function sectionOf(place: Pick<CoastPlace, "kind" | "tags">): CoastSection {
  if (place.kind === "맛집") return "맛집";
  if (place.tags.includes("물가 체험")) return "물놀이";
  if (place.kind === "포구" && place.tags.includes("배·물 체험") && !place.tags.includes("포구")) return "배 타기";
  if (place.kind === "해안 명소" && place.tags.includes("지질·풍경")) return "해안 절경";
  return "포구·이야기";
}

/** 카드 왼쪽 위 이름표. 맛집 섹션은 식당(맛집)과 카페(#카페)를 나눠 보여 줍니다. */
export function badgeOf(place: Pick<CoastPlace, "kind" | "tags">): string {
  const section = sectionOf(place);
  if (section === "맛집" && place.tags.includes("카페")) return "카페";
  return section;
}

/** 섹션별로 나눕니다. 화면은 COAST_SECTIONS 순서대로 섹션을 그립니다. */
export function groupBySection(places: CoastPlace[]): Record<CoastSection, CoastPlace[]> {
  const groups: Record<CoastSection, CoastPlace[]> = { 물놀이: [], "배 타기": [], "해안 절경": [], "포구·이야기": [], 맛집: [] };
  for (const p of places) groups[sectionOf(p)].push(p);
  return groups;
}

/** 권역 탭에 붙일 개수. */
export function countByArea(places: CoastPlace[]): Record<CoastArea, number> {
  const counts: Record<CoastArea, number> = { 제주시: 0, 동부: 0, 서귀포시: 0, 서부: 0 };
  for (const p of places) counts[p.area] += 1;
  return counts;
}

/** 해시태그 줄. 많이 쓰인 태그가 앞에 오고, 같으면 가나다순입니다. */
export function popularTags(places: CoastPlace[]): string[] {
  const counts = new Map<string, number>();
  for (const p of places) for (const t of p.tags) counts.set(t, (counts.get(t) ?? 0) + 1);
  return [...counts.entries()].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0], "ko")).map(([t]) => t);
}
