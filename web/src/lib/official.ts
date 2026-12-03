// 공식 안내 링크와 "보기만 해 주세요" 주의를 붙이는 표.
// 운항 시간·요금·개방 여부처럼 자주 바뀌는 정보는 이 서비스가 적지 않고, 공식 안내로 보냅니다.
// 장소를 더하면 아래 GUIDES 표에 한 줄을 더합니다. (주소는 브라우저로 열어 확인한 것만 넣음, 2026-12-01)

export type OfficialLink = { label: string; url: string };

/** 해녀: 해녀 작업장·마을어장 / 보호구역: 천연기념물·지질명소처럼 보호하는 곳 */
export type Caution = "해녀" | "보호구역";

export type PlaceGuide = {
  needs: string[]; // 공식 안내에서 확인할 것 (예: "운항 시간", "요금")
  links: OfficialLink[];
  cautions: Caution[];
};

// 공식 안내 사이트. 비짓제주 = 제주관광공사 공식 관광정보 포털, 여객선예매 = 한국해운조합
const visitJeju = (label: string, contentsId: string): OfficialLink => ({
  label,
  url: `https://www.visitjeju.net/kr/detail/view?contentsid=${contentsId}`,
});
const FERRY: OfficialLink = { label: "여객선 운항·예매 (한국해운조합)", url: "https://island.theksa.co.kr/" };

// 장소 이름 → 안내. 이름은 coast-sample.json 의 title 과 같아야 합니다(테스트가 검사).
const GUIDES: Record<string, Partial<PlaceGuide>> = {
  성산일출봉: { needs: ["관람 시간", "입장료"], links: [visitJeju("비짓제주 · 성산일출봉", "CONT_000000000500349")], cautions: ["보호구역"] },
  용머리해안: {
    needs: ["개방 여부(물때·날씨)", "입장료"],
    links: [visitJeju("비짓제주 · 용머리해안", "CONT_000000000500471")],
    cautions: ["보호구역"],
  },
  "대포동 주상절리대": {
    needs: ["관람 시간", "입장료"],
    links: [visitJeju("비짓제주 · 대포해안 주상절리대", "CNTS_000000000020476")],
    cautions: ["보호구역"],
  },
  쇠소깍: { needs: ["배 타기 운항 시간", "요금"], links: [visitJeju("비짓제주 · 쇠소깍", "CONT_000000000500384")] },
  한림항: { needs: ["비양도 배 운항 시간", "요금"], links: [visitJeju("비짓제주 · 비양도", "CONT_000000000500267"), FERRY] },
  모슬포항: {
    needs: ["가파도·마라도 배 운항 시간", "요금"],
    links: [visitJeju("비짓제주 · 마라도 정기여객선", "CNTS_200000000007473"), visitJeju("비짓제주 · 가파도", "CNTS_000000000018432"), FERRY],
  },
  성산항: { needs: ["우도 배 운항 시간", "요금"], links: [visitJeju("비짓제주 · 성산항", "CNTS_000000000000978"), FERRY] },
  자구내포구: { needs: ["차귀도 배 운항 시간", "요금"], links: [visitJeju("비짓제주 · 차귀도", "CONT_000000000500612")] },
  화순금모래해수욕장: { needs: ["담수풀장 개방 기간"], links: [visitJeju("비짓제주 · 화순 담수풀장", "CNTS_000000000018798")] },
  사계해안: { cautions: ["보호구역"] }, // 사람·동물 발자국 화석 지대
  수월봉: { cautions: ["보호구역"] }, // 지질명소
  광치기해변: { cautions: ["해녀"] }, // 썰물 때 드러나는 바위 해안이 마을어장
};

/** 안내 표에 있는 장소 이름 목록 (테스트용) */
export const GUIDED_TITLES = Object.keys(GUIDES);

/**
 * 한 장소의 공식 안내와 주의. 표에 없고 해녀 태그도 없으면 null.
 * 해시태그 "해녀" 가 붙은 곳(해녀 마을 포구 등)은 표에 없어도 해녀 주의를 붙입니다.
 */
export function guideFor(place: { title: string; tags: string[]; kind: string }): PlaceGuide | null {
  const row = GUIDES[place.title] ?? {};
  const cautions = new Set<Caution>(row.cautions ?? []);
  // 해녀 식당가(맛집)는 작업장이 아니므로 뺍니다.
  if (place.tags.includes("해녀") && place.kind !== "맛집") cautions.add("해녀");
  const guide: PlaceGuide = { needs: row.needs ?? [], links: row.links ?? [], cautions: [...cautions] };
  return guide.needs.length || guide.links.length || guide.cautions.length ? guide : null;
}

/** 결항: 배를 타는 곳(태그 "배 타기") / 물가: 바닷가 장소 전부(맛집 제외) — 문구는 brand.ts 의 SAFETY_TEXT */
export type Safety = "결항" | "물가";

/** 장소 상세에 붙일 안전 문구 (트윈쉽스 참고자료 3.7). 맛집은 붙이지 않습니다. */
export function safetyFor(place: { tags: string[]; kind: string }): Safety[] {
  if (place.kind === "맛집") return [];
  return place.tags.includes("배 타기") ? ["결항", "물가"] : ["물가"];
}
