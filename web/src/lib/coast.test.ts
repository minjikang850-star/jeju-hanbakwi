import { describe, expect, it } from "vitest";
import { areaCovers, COAST_AREAS, COAST_KINDS, countByArea, filterCoast, fromApiCoast, groupBySection, loadCoastPlaces, sectionOf, badgeOf, tagsOf, tagLabel, matchesQuery, popularTags, type ApiCoastPlace, type CoastPlace } from "./coast";
import { COAST_TEXT, HERO_IMAGE } from "./brand";

const place = (id: number, kind: CoastPlace["kind"], area: CoastPlace["area"], tags: string[]): CoastPlace => ({
  id, title: `곳${id}`, kind, area, address: "", lat: 33.4, lng: 126.5, one_liner: "", tags,
});

const places = [
  place(1, "해변", "서부", ["노을", "해수욕"]),
  place(2, "포구", "서부", ["배 타기"]),
  place(3, "해안 명소", "동부", ["노을"]),
];

describe("filterCoast", () => {
  it("조건이 없으면 모두 돌려준다", () => {
    expect(filterCoast(places, { area: null, tag: null })).toHaveLength(3);
  });
  it("권역과 태그를 함께 건다", () => {
    expect(filterCoast(places, { area: "서부", tag: "노을" }).map((p) => p.id)).toEqual([1]);
  });
  it("맞는 곳이 없으면 빈 배열", () => {
    expect(filterCoast(places, { area: "제주시", tag: null })).toEqual([]);
  });
});

describe("검색어 (matchesQuery · filterCoast 의 query)", () => {
  const sea = { ...place(9, "해변", "동부", ["노을"]), title: "월정리해수욕장", address: "제주시 구좌읍", one_liner: "카페가 늘어선 해변" };
  it("이름·주소·소개·태그·종류·권역 어디에 있어도 찾는다", () => {
    for (const q of ["월정리", "구좌읍", "카페", "노을", "해변", "동부"]) expect(matchesQuery(sea, q)).toBe(true);
  });
  it("낱말마다 따로 찾아 모두 맞아야 한다 (# 는 무시)", () => {
    expect(matchesQuery(sea, "월정리 해변")).toBe(true); // 이름 + 종류
    expect(matchesQuery(sea, "#노을 카페")).toBe(true);
    expect(matchesQuery(sea, "월정리 서부")).toBe(false); // 권역이 다름
  });
  it("없는 말이면 걸리지 않고, 빈 검색어는 모두 남긴다", () => {
    expect(matchesQuery(sea, "한라산")).toBe(false);
    expect(filterCoast(places, { area: null, tag: null, query: "  " })).toHaveLength(3);
  });
  it("filterCoast 로 걸어도 낱말을 나눠 찾는다 (실제 데이터)", () => {
    const found = filterCoast(loadCoastPlaces(), { area: null, tag: null, query: "월정리 해변" });
    expect(found.map((p) => p.title)).toContain("월정리해수욕장");
    for (const p of found) expect(matchesQuery(p, "월정리") && matchesQuery(p, "해변")).toBe(true);
  });
  it("검색어와 권역을 함께 건다", () => {
    expect(filterCoast([...places, sea], { area: "동부", tag: null, query: "노을" }).map((p) => p.id)).toEqual([3, 9]);
  });
});

describe("areaCovers", () => {
  const img = { src: "s", author: "a", license: "CC0", page: "p" };
  it("권역마다 사진이 있는 첫 곳을 고르고, 없으면 null", () => {
    const covers = areaCovers([place(1, "해변", "서부", []), { ...place(2, "포구", "서부", []), image: img }, { ...place(3, "해변", "서부", []), image: img }]);
    expect(covers["서부"]?.id).toBe(2);
    expect(covers["제주시"]).toBeNull();
  });
  it("임시 데이터는 네 권역 모두 대표 사진이 있다", () => {
    const covers = areaCovers(loadCoastPlaces());
    for (const a of COAST_AREAS) expect(covers[a]).not.toBeNull();
  });
});

describe("테마 배너 (brand.ts)", () => {
  it("배너의 해시태그가 데이터에 있다", () => {
    const tags = popularTags(loadCoastPlaces());
    for (const t of COAST_TEXT.themes) for (const x of tagsOf(t.tag)) expect(tags).toContain(x);
  });
  it("포구·맛집 배너는 #포구 #맛집 #카페 로 나눠 보이고, 셋 중 하나만 있어도 걸린다", () => {
    expect(tagLabel("포구·맛집")).toBe("#포구 #맛집 #카페");
    expect(tagLabel("노을")).toBe("#노을");
    const hits = filterCoast(loadCoastPlaces(), { area: null, tag: "포구·맛집" });
    expect(hits.some((p) => p.kind === "포구")).toBe(true);
    expect(hits.some((p) => p.tags.includes("카페"))).toBe(true);
  });
});

describe("sectionOf · groupBySection · countByArea · popularTags", () => {
  it("섹션은 하러 가는 일로 나눈다: 물놀이 · 배 타기 · 해안 절경 · 포구·이야기 · 맛집", () => {
    expect(sectionOf({ kind: "해변", tags: ["해수욕", "물가 체험"] })).toBe("물놀이");
    expect(sectionOf({ kind: "포구", tags: ["스노클링", "물가 체험"] })).toBe("물놀이");
    expect(sectionOf({ kind: "포구", tags: ["배 타기", "배·물 체험"] })).toBe("배 타기");
    expect(sectionOf({ kind: "포구", tags: ["배 타기", "배·물 체험", "포구"] })).toBe("포구·이야기"); // 배가 뜨는 항구
    expect(sectionOf({ kind: "해안 명소", tags: ["산책", "지질·풍경"] })).toBe("해안 절경");
    expect(sectionOf({ kind: "해안 명소", tags: ["해녀"] })).toBe("포구·이야기");
    expect(sectionOf({ kind: "맛집", tags: ["물가 체험"] })).toBe("맛집");
    // 카드 이름표: 맛집 섹션은 식당이면 맛집, #카페면 카페. 다른 섹션은 섹션 이름 그대로
    expect(badgeOf({ kind: "맛집", tags: ["회", "맛집"] })).toBe("맛집");
    expect(badgeOf({ kind: "맛집", tags: ["카페"] })).toBe("카페");
    expect(badgeOf({ kind: "해변", tags: ["물가 체험", "카페"] })).toBe("물놀이");
  });
  it("실제 135곳: 물놀이 14 · 배 타기 9 · 해안 절경 17 · 포구·이야기 19 · 맛집 76", () => {
    const g = groupBySection(loadCoastPlaces());
    expect(Object.fromEntries(Object.entries(g).map(([k, v]) => [k, v.length]))).toEqual({ 물놀이: 14, "배 타기": 9, "해안 절경": 17, "포구·이야기": 19, 맛집: 76 });
    // 맛집은 음식 종류(첫 태그)마다 4곳 이상 있어 고를 수 있습니다.
    const kinds = ["한식", "해산물", "갈치", "회", "국수", "해장국", "흑돼지·고기", "중식", "일식", "양식", "버거·분식", "카페"];
    for (const k of kinds) expect(g.맛집.filter((p) => p.tags[0] === k).length, k).toBeGreaterThanOrEqual(4);
    expect(g.맛집.every((p) => kinds.includes(p.tags[0]))).toBe(true);
    expect(g["배 타기"].map((p) => p.title)).toContain("우도 잠수함");
    expect(g["포구·이야기"].map((p) => p.title)).toEqual(expect.arrayContaining(["제주해녀박물관", "하도리 철새도래지", "한림항"]));
  });
  it("권역 개수를 센다 (없는 권역은 0)", () => {
    expect(countByArea(places)).toEqual({ 제주시: 0, 동부: 1, 서귀포시: 0, 서부: 2 });
  });
  it("많이 쓰인 태그가 앞에 온다", () => {
    expect(popularTags(places)[0]).toBe("노을");
  });
});

describe("fromApiCoast (서버 모양 → 화면 모양)", () => {
  it("사진이 없으면 image 칸이 없다", () => {
    const p = fromApiCoast({ ...place(1, "포구", "서부", []), image_url: null, image_credit: null, image_source_url: null });
    expect(p).not.toHaveProperty("image");
    expect(p).not.toHaveProperty("image_url");
  });

  it("시드가 넣은 모양을 되돌리면 원본 JSON 과 같다 (seed_coast.sql 은 출처를 '지은이 · 라이선스' 로 합침)", () => {
    for (const original of loadCoastPlaces()) {
      const { image, ...rest } = original;
      const api: ApiCoastPlace = {
        ...rest,
        image_url: image?.src ?? null,
        image_credit: image ? `${image.author} · ${image.license}` : null,
        image_source_url: image?.page ?? null,
      };
      expect(fromApiCoast(api)).toEqual(original);
    }
  });
});

describe("임시 데이터", () => {
  it("종류·권역이 정해진 값 안에 있고 id 가 겹치지 않는다", () => {
    const data = loadCoastPlaces();
    expect(data.length).toBeGreaterThan(0);
    for (const p of data) {
      expect(COAST_KINDS).toContain(p.kind);
      expect(COAST_AREAS).toContain(p.area);
    }
    expect(new Set(data.map((p) => p.id)).size).toBe(data.length);
  });
  it("맛집 76곳은 모두 사진과 출처가 있다", () => {
    const food = loadCoastPlaces().filter((p) => p.kind === "맛집");
    expect(food.filter((p) => !p.image?.author || !p.image.license).map((p) => p.title)).toEqual([]);
  });

  it("id 가 겹치지 않고 작은 번호부터 차례로 있다 (DB 시드 supabase/seed_coast.sql 이 같은 번호를 씀, 지운 맛집 번호는 비어 있음)", () => {
    const ids = loadCoastPlaces().map((p) => p.id);
    expect(ids[0]).toBe(1);
    expect(ids).toEqual([...new Set(ids)].sort((a, b) => a - b));
  });

  it("사진은 공공데이터(공공누리 제1·3유형, 비짓제주 오픈 API, 출처 표시)와 저작권 걱정 없는 것(CC0·퍼블릭 도메인·Unsplash)만, next.config 가 허용한 주소에서 쓴다", () => {
    const images = loadCoastPlaces().flatMap((p) => (p.image ? [p.image] : []));
    expect(images.length).toBeGreaterThan(0);
    for (const img of images) {
      expect(["CC0", "Public domain", "공공누리 제1유형", "공공누리 제3유형", "공공데이터 이용허락 제한 없음", "Unsplash"]).toContain(img.license);
      expect(img.src).toMatch(/^https:\/\/(thumb\.wikimedia\.org\/wikipedia\/commons\/|tong\.visitkorea\.or\.kr\/cms\/|api\.cdn\.visitjeju\.net\/photomng\/|images\.unsplash\.com\/photo-)/);
      expect(img.author).not.toBe("");
      expect(img.page).toMatch(/^https:\/\/(commons\.wikimedia\.org\/wiki\/File:|api\.visitkorea\.or\.kr\/|www\.visitjeju\.net\/kr\/detail\/view\?contentsid=|unsplash\.com\/photos\/)/);
    }
  });

  it("맛집을 뺀 모든 장소에 사진이 있다 (빠진 곳 없음)", () => {
    const missing = loadCoastPlaces().filter((p) => p.kind !== "맛집" && !p.image).map((p) => p.title);
    expect(missing).toEqual([]);
  });
});

describe("메인 배너 사진 (brand.ts HERO_IMAGE)", () => {
  it("저작권 걱정 없는 사진(CC0·퍼블릭 도메인·Unsplash 라이선스)이고, next.config 가 허용한 주소이며 출처가 있다", () => {
    expect(["CC0", "Public domain", "Unsplash"]).toContain(HERO_IMAGE.license);
    expect(HERO_IMAGE.src).toMatch(/^https:\/\/(thumb\.wikimedia\.org\/wikipedia\/commons\/|images\.unsplash\.com\/photo-)/);
    expect(HERO_IMAGE.page).toMatch(/^https:\/\/(commons\.wikimedia\.org\/wiki\/File:|unsplash\.com\/photos\/)/);
    expect(HERO_IMAGE.author).not.toBe("");
  });
});
