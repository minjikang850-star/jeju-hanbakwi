import { describe, expect, it } from "vitest";
import { MAP_CATEGORIES, mapCategoryOf } from "./mapCategory";

describe("지도 점 색 (장소 종류별)", () => {
  it("카드 이름표와 같은 기준으로 나눕니다", () => {
    expect(mapCategoryOf({ kind: "해변", tags: ["물가 체험"] })).toBe("water");
    expect(mapCategoryOf({ kind: "포구", tags: ["배·물 체험"] })).toBe("boat");
    expect(mapCategoryOf({ kind: "해안 명소", tags: ["지질·풍경"] })).toBe("cliff");
    expect(mapCategoryOf({ kind: "포구", tags: ["포구"] })).toBe("port");
    expect(mapCategoryOf({ kind: "맛집", tags: [] })).toBe("food");
    expect(mapCategoryOf({ kind: "맛집", tags: ["카페"] })).toBe("cafe");
  });

  it("범례의 색 이름은 겹치지 않습니다", () => {
    const keys = MAP_CATEGORIES.map((c) => c.key);
    expect(new Set(keys).size).toBe(keys.length);
  });
});
