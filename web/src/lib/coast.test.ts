import { describe, expect, it } from "vitest";
import { COAST_AREAS, COAST_KINDS, countByArea, filterCoast, fromApiCoast, groupByKind, loadCoastPlaces, popularTags, type ApiCoastPlace, type CoastPlace } from "./coast";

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

describe("groupByKind · countByArea · popularTags", () => {
  it("종류별로 나눈다", () => {
    const g = groupByKind(places);
    expect(g["해변"].map((p) => p.id)).toEqual([1]);
    expect(g["포구"].map((p) => p.id)).toEqual([2]);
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

  it("id 가 1부터 빠짐없이 이어진다 (DB 시드 supabase/seed_coast.sql 이 같은 번호를 씀)", () => {
    const ids = loadCoastPlaces().map((p) => p.id);
    expect(ids).toEqual(ids.map((_, i) => i + 1));
  });

  it("사진은 저작권 걱정 없는 것(CC0·퍼블릭 도메인)만, next.config 가 허용한 주소에서 쓴다", () => {
    const images = loadCoastPlaces().flatMap((p) => (p.image ? [p.image] : []));
    expect(images.length).toBeGreaterThan(0);
    for (const img of images) {
      expect(["CC0", "Public domain"]).toContain(img.license);
      expect(img.src.startsWith("https://thumb.wikimedia.org/wikipedia/commons/")).toBe(true);
      expect(img.author).not.toBe("");
      expect(img.page.startsWith("https://commons.wikimedia.org/wiki/File:")).toBe(true);
    }
  });
});
