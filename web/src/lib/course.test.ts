import { describe, expect, it } from "vitest";
import { COAST_AREAS, loadCoastPlaces } from "./coast";
import {
  buildCourse,
  COMPANION_PREFS,
  COMPANIONS,
  distanceKm,
  formatTime,
  loopOrder,
  MEAL_DETOUR_KM,
  moveMinutes,
  pickMeal,
  type CourseOptions,
} from "./course";
import { COURSE_TEXT } from "./brand";

const places = loadCoastPlaces();
const opts = (o: Partial<CourseOptions> = {}): CourseOptions => ({ duration: "반나절", area: "동부", tag: null, companion: null, variant: 0, ...o });

describe("formatTime · distanceKm", () => {
  it("분을 시:분으로 바꾼다", () => {
    expect(formatTime(9 * 60)).toBe("09:00");
    expect(formatTime(13 * 60 + 5)).toBe("13:05");
  });
  it("성산일출봉–성산항은 가깝고, 제주시–서귀포는 멀다", () => {
    const byId = (id: number) => places.find((p) => p.id === id)!;
    expect(distanceKm(byId(7), byId(21))).toBeLessThan(3);
    expect(distanceKm(byId(15), byId(19))).toBeGreaterThan(25);
  });
  it("이동 시간: 가까워도 10분, 멀면 10분 단위로 늘어난다", () => {
    expect(moveMinutes(0.3)).toBe(10);
    expect(moveMinutes(18.5)).toBe(40);
    expect(moveMinutes(27.5)).toBe(60);
  });
  it("한 바퀴 순서: 제주시 → 동부 → 서귀포 → 서부", () => {
    const byId = (id: number) => places.find((p) => p.id === id)!;
    const order = [15, 7, 11, 2].map((id) => loopOrder(byId(id)));
    expect([...order].sort((a, b) => a - b)).toEqual(order);
  });
});

describe("buildCourse", () => {
  it("반나절: 구경 2곳 + 점심 1곳, 마지막이 점심", () => {
    const { stops } = buildCourse(places, opts());
    expect(stops).toHaveLength(3);
    expect(stops.at(-1)!.label).toBe("점심");
    expect(stops.at(-1)!.place.kind).toBe("맛집");
    expect(stops.some((s) => s.place.kind === "포구")).toBe(true);
  });

  it("하루: 6곳, 점심·저녁이 한 번씩, 시각은 점점 늦어진다", () => {
    const { stops, endTime } = buildCourse(places, opts({ duration: "하루" }));
    expect(stops).toHaveLength(6);
    expect(stops.filter((s) => s.label === "점심")).toHaveLength(1);
    expect(stops.at(-1)!.label).toBe("저녁");
    const times = stops.map((s) => s.time);
    expect([...times].sort()).toEqual(times);
    expect(endTime > times.at(-1)!).toBe(true);
  });

  it("모든 권역에서 고른 권역 안의 곳만, 겹치지 않게 넣는다", () => {
    for (const area of COAST_AREAS) {
      const { stops } = buildCourse(places, opts({ duration: "하루", area }));
      expect(stops.length).toBeGreaterThanOrEqual(5);
      expect(stops.every((s) => s.place.area === area)).toBe(true);
      expect(new Set(stops.map((s) => s.place.id)).size).toBe(stops.length);
    }
  });

  it("태그를 고르면 그 태그가 있는 곳을 먼저 넣는다", () => {
    const { stops } = buildCourse(places, opts({ area: "서부", tag: "노을" }));
    expect(stops.some((s) => s.place.tags.includes("노을"))).toBe(true);
  });

  it("variant 를 바꾸면 다른 코스가 나온다", () => {
    const ids = (v: number) => buildCourse(places, opts({ variant: v })).stops.map((s) => s.place.id).join();
    expect(ids(0)).not.toBe(ids(1));
  });

  it("장소가 없으면 빈 코스", () => {
    expect(buildCourse([], opts()).stops).toEqual([]);
  });
});

describe("누구와 가는지(동행)", () => {
  const byId = (id: number) => places.find((p) => p.id === id)!;
  const sights = (o: Partial<CourseOptions>) => buildCourse(places, opts(o)).stops.filter((s) => s.place.kind !== "맛집");

  it("동행마다 안내 문구가 있고, 고를 태그가 실제 데이터에 있다", () => {
    const allTags = new Set(places.flatMap((p) => p.tags));
    for (const who of COMPANIONS) {
      expect(COURSE_TEXT.companionHints[who]).toBeTruthy();
      for (const t of [...COMPANION_PREFS[who].sights, ...COMPANION_PREFS[who].meals]) expect(allTags).toContain(t);
    }
  });

  it("연인과: 서부의 해변·해안 명소는 노을·산책 태그가 있는 곳만 넣는다", () => {
    // 서부 포구(한림항·모슬포항)에는 노을·산책 태그가 없어서 포구 칸은 원래대로 채워진다
    const stops = sights({ duration: "하루", area: "서부", companion: "연인과" }).filter((s) => s.place.kind !== "포구");
    expect(stops.length).toBeGreaterThan(0);
    expect(stops.every((s) => s.place.tags.some((t) => ["노을", "산책"].includes(t)))).toBe(true);
  });

  it("동행에 따라 같은 권역이라도 다른 코스가 나온다", () => {
    const ids = (companion: CourseOptions["companion"]) =>
      buildCourse(places, opts({ duration: "하루", area: "동부", companion })).stops.map((s) => s.place.id).join();
    expect(ids("친구와")).not.toBe(ids("연인과"));
  });

  it("직접 고른 테마 태그가 동행보다 먼저다", () => {
    const stops = sights({ area: "동부", tag: "일출", companion: "아이와 가족" });
    expect(stops.some((s) => s.place.tags.includes("일출"))).toBe(true);
  });

  it("맞는 곳이 없어도 코스가 비지 않는다 (모든 권역 · 모든 동행)", () => {
    for (const area of COAST_AREAS) {
      for (const companion of COMPANIONS) {
        expect(buildCourse(places, opts({ duration: "하루", area, companion })).stops.length).toBeGreaterThanOrEqual(5);
      }
    }
  });

  it("식사: 가까운 곳에 동행에게 맞는 식당이 있으면 그곳, 너무 멀면 가장 가까운 곳", () => {
    const meals = places.filter((p) => p.kind === "맛집");
    const hallim = byId(17); // 한림항: 한림항 앞 식당가(해산물)가 가장 가깝고 한담 카페 거리가 조금 떨어져 있음
    expect(pickMeal(meals, hallim, null)!.title).toBe("한림항 앞 식당가");
    const cafe = pickMeal(meals, hallim, "연인과")!;
    expect(cafe.tags).toContain("카페");
    expect(distanceKm(hallim, cafe)).toBeLessThanOrEqual(MEAL_DETOUR_KM);
    // 성산항 근처에는 8km 안에 카페가 없어서 가장 가까운 식당을 그대로 쓴다
    const seongsan = byId(21);
    expect(pickMeal(meals, seongsan, "연인과")!.id).toBe(pickMeal(meals, seongsan, null)!.id);
  });
});
