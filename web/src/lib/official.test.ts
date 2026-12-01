import { describe, expect, it } from "vitest";
import { loadCoastPlaces } from "./coast";
import { GUIDED_TITLES, guideFor } from "./official";

const places = loadCoastPlaces();
const byTitle = (title: string) => places.find((p) => p.title === title)!;

describe("guideFor (공식 안내·주의)", () => {
  it("표의 이름은 모두 실제 데이터에 있다 (이름이 바뀌면 안내가 조용히 사라지지 않게)", () => {
    const titles = new Set(places.map((p) => p.title));
    for (const t of GUIDED_TITLES) expect(titles).toContain(t);
  });

  it("링크는 확인한 공식 사이트(https)로만 간다", () => {
    for (const p of places) {
      for (const link of guideFor(p)?.links ?? []) {
        expect(link.url).toMatch(/^https:\/\/(www\.visitjeju\.net\/kr\/detail\/view\?contentsid=|island\.theksa\.co\.kr\/)/);
        expect(link.label).not.toBe("");
      }
    }
  });

  it("확인할 것(운항 시간·요금·개방 여부)이 있으면 공식 링크도 반드시 있다", () => {
    for (const p of places) {
      const g = guideFor(p);
      if (g && g.needs.length > 0) expect(g.links.length).toBeGreaterThan(0);
    }
  });

  it("배를 타는 포구는 운항 시간·요금 안내가 있다", () => {
    for (const p of places.filter((p) => p.kind === "포구" && p.tags.includes("배 타기"))) {
      expect(guideFor(p)?.needs.join(" ")).toContain("운항 시간");
    }
  });

  it("해녀 태그가 있는 포구는 표에 없어도 해녀 주의가 붙고, 해녀 식당가(맛집)는 붙지 않는다", () => {
    expect(guideFor(byTitle("법환포구"))?.cautions).toEqual(["해녀"]);
    expect(guideFor(byTitle("김녕항"))?.cautions).toEqual(["해녀"]);
    expect(guideFor(byTitle("세화 해녀 식당가"))).toBeNull();
  });

  it("보호구역은 보호구역 주의, 아무 안내도 없는 곳은 null", () => {
    expect(guideFor(byTitle("성산일출봉"))?.cautions).toContain("보호구역");
    expect(guideFor(byTitle("함덕해수욕장"))).toBeNull();
  });
});
