import { describe, expect, it } from "vitest";
import { loadCoastPlaces } from "./coast";
import { kakaoDirectionsUrl, kakaoMapUrl, nearbyPlaces, sunSpots, TRAVEL_FIELD_KEYS } from "./place";
import { PLACE_TEXT } from "./brand";

const places = loadCoastPlaces();
const byTitle = (t: string) => places.find((p) => p.title === t)!;

describe("sunSpots (일출·일몰 명소)", () => {
  it("#일출 은 일출 명소, #노을 은 일몰 명소, 둘 다 없으면 빈 목록", () => {
    expect(sunSpots(byTitle("성산일출봉"))).toEqual(["일출"]);
    expect(sunSpots(byTitle("협재해수욕장"))).toEqual(["일몰"]);
    expect(sunSpots(byTitle("김녕해수욕장"))).toEqual([]);
  });
  it("임시 데이터에 일출 명소와 일몰 명소가 모두 있다", () => {
    expect(places.some((p) => sunSpots(p).includes("일출"))).toBe(true);
    expect(places.some((p) => sunSpots(p).includes("일몰"))).toBe(true);
  });
});

describe("nearbyPlaces", () => {
  const seongsan = byTitle("성산일출봉");
  const near = nearbyPlaces(places, seongsan);

  it("자기 자신은 빼고, 가까운 순서로 4곳", () => {
    expect(near).toHaveLength(4);
    expect(near.map((n) => n.place.id)).not.toContain(seongsan.id);
    for (let i = 1; i < near.length; i++) expect(near[i].km).toBeGreaterThanOrEqual(near[i - 1].km);
  });
  it("성산일출봉 가까이에는 광치기해변이 있다", () => {
    expect(near.map((n) => n.place.title)).toContain("광치기해변");
  });
});

describe("카카오맵 링크", () => {
  it("이름과 좌표가 들어간 공개 주소", () => {
    const p = byTitle("성산항");
    expect(kakaoMapUrl(p)).toBe(`https://map.kakao.com/link/map/${encodeURIComponent("성산항")},${p.lat},${p.lng}`);
    expect(kakaoDirectionsUrl(p).startsWith("https://map.kakao.com/link/to/")).toBe(true);
  });
});

describe("여행 정보 칸 (GET /coast/{id}/info)", () => {
  it("모든 칸에 화면 이름이 있다", () => {
    for (const key of TRAVEL_FIELD_KEYS) expect(PLACE_TEXT.infoLabels[key]).toBeTruthy();
  });
  it("주소는 한국관광공사 공식 주소 모양(제주시·서귀포시로 시작)", () => {
    for (const p of places) expect(p.address).toMatch(/^(제주시|서귀포시) /);
  });
});
