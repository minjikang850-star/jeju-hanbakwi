import { describe, expect, it } from "vitest";
import { COAST_AREAS, loadCoastPlaces } from "./coast";
import {
  buildCourse,
  COMPANION_PREFS,
  COMPANIONS,
  distanceKm,
  effectiveTags,
  formatDuration,
  formatTime,
  kakaoRouteUrl,
  loopOrder,
  MEAL_DETOUR_KM,
  moveMinutes,
  pickMeal,
  applyRoadLegs,
  roadMoveMinutes,
  summarizeCourse,
  TASTES,
  tasteGroups,
  tasteSummary,
  toMinutes,
  type CourseOptions,
} from "./course";
import { COURSE_TEXT } from "./brand";

const places = loadCoastPlaces();
const opts = (o: Partial<CourseOptions> = {}): CourseOptions => ({ duration: "반나절", area: "동부", tags: [], companion: null, variant: 0, ...o });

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
  it("이동수단: 도보는 시속 4km, 대중교통은 시속 20km + 기다리기 10분, 1km 이하는 걸어서", () => {
    // 직선 10km → 길 13km
    expect(moveMinutes(10, "car")).toBe(20); // 19.5분
    expect(moveMinutes(10, "walk")).toBe(200); // 195분
    expect(moveMinutes(10, "transit")).toBe(50); // 39 + 10
    expect(moveMinutes(0.5, "transit")).toBe(10); // 0.65km → 걸어서 9.75분
    expect(moveMinutes(10, "walk")).toBeGreaterThan(moveMinutes(10, "transit"));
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
    const { stops } = buildCourse(places, opts({ area: "서부", tags: ["노을"] }));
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
    const stops = sights({ area: "동부", tags: ["일출"], companion: "아이와 가족" });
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
    const dodu = byId(16); // 도두항: 물회 집(순옥이네명가)이 가장 가깝고 용담 해안 카페(인그리드)가 조금 떨어져 있음
    expect(pickMeal(meals, dodu, null)!.title).toBe("순옥이네명가");
    const cafe = pickMeal(meals, dodu, "연인과")!;
    expect(cafe.tags).toContain("카페");
    expect(distanceKm(dodu, cafe)).toBeLessThanOrEqual(MEAL_DETOUR_KM);
    // 성산항 근처에는 8km 안에 국숫집이 없어서 (혼자: 국수) 가장 가까운 식당을 그대로 쓴다
    const seongsan = byId(21);
    expect(pickMeal(meals, seongsan, "혼자")!.id).toBe(pickMeal(meals, seongsan, null)!.id);
  });

  it("맛집 해시태그(#카페)를 고르면 식사 칸을 그 맛집으로 채우고, 구경할 곳은 그대로 코스가 된다", () => {
    const area = COAST_AREAS.find((a) => places.some((p) => p.area === a && p.kind === "맛집" && p.tags.includes("카페")))!;
    const course = buildCourse(places, opts({ duration: "하루", area, tags: ["카페"] }));
    const meals = course.stops.filter((s) => s.label === "점심" || s.label === "저녁");
    expect(meals.length).toBeGreaterThan(0);
    expect(meals[0].place.tags).toContain("카페");
    expect(course.stops.length).toBeGreaterThanOrEqual(5);
  });
});

describe("취향 → 해시태그 여러 개", () => {
  const available = ["맛집", "노을", "산책", "카페", "서핑", "회", "새태그"];

  it("취향별로 나누고 데이터에 없는 태그는 빼며, \"맛집\"은 고르지 않고, 어디에도 없는 태그는 \"그 밖에\"로", () => {
    const groups = tasteGroups(available);
    expect(groups.map((g) => [g.key, g.tags])).toEqual([
      ["play", ["서핑"]],
      ["view", ["노을"]],
      ["walk", ["산책"]],
      ["food", ["카페", "회"]],
      ["etc", ["새태그"]],
    ]);
  });

  it("시험용 데이터(DB 시드 원본)의 태그는 \"맛집\" 말고 모두 네 취향 중 하나에 들어 있다", () => {
    const all = [...new Set(places.flatMap((p) => p.tags))];
    expect(tasteGroups(all).some((g) => g.key === "etc")).toBe(false);
    const known = new Set<string>(TASTES.flatMap((t) => t.tags));
    expect(all.filter((t) => t !== "맛집" && !known.has(t))).toEqual([]);
  });

  it("코스에 쓸 태그: 고른 해시태그 + 해시태그를 안 고른 취향은 그 취향 전부", () => {
    const groups = tasteGroups(available);
    expect(effectiveTags(groups, [], [])).toEqual([]);
    expect(effectiveTags(groups, ["food"], [])).toEqual(["카페", "회"]);
    expect(effectiveTags(groups, ["food", "view"], ["카페"])).toEqual(["카페", "노을"]);
    expect(tasteSummary(groups, ["food", "view"], ["카페"])).toBe("#카페 · 풍경 · 사진");
    expect(tasteSummary(groups, [], [])).toBe("");
  });

  it("해시태그를 여러 개 고르면 코스에 골고루 들어간다 (#노을 + #산책, 서부 하루)", () => {
    const area = "서부";
    const has = (t: string) => places.some((p) => p.area === area && p.kind !== "맛집" && p.tags.includes(t));
    const both = ["노을", "산책"].filter(has);
    expect(both.length).toBe(2);
    const { stops } = buildCourse(places, opts({ duration: "하루", area, tags: both }));
    for (const t of both) expect(stops.some((s) => s.place.tags.includes(t))).toBe(true);
  });

  it("구경 태그와 맛집 태그를 함께 고르면 구경할 곳과 식사 칸이 각각 따른다", () => {
    const area = COAST_AREAS.find((a) => places.some((p) => p.area === a && p.kind === "맛집" && p.tags.includes("카페")))!;
    const course = buildCourse(places, opts({ duration: "하루", area, tags: ["카페", "산책"] }));
    expect(course.stops.some((s) => (s.label === "점심" || s.label === "저녁") && s.place.tags.includes("카페"))).toBe(true);
    expect(course.stops.length).toBeGreaterThanOrEqual(5);
  });
});

describe("summarizeCourse (지도·구간 안내)", () => {
  it("구간은 장소 수보다 하나 적고, 번호·시각이 일정과 맞는다", () => {
    const course = buildCourse(places, opts({ duration: "하루", area: "서부" }));
    const { legs } = summarizeCourse(course);
    expect(legs).toHaveLength(course.stops.length - 1);
    legs.forEach((leg, i) => {
      const [a, b] = [course.stops[i], course.stops[i + 1]];
      expect([leg.fromNo, leg.toNo]).toEqual([i + 1, i + 2]);
      expect([leg.from.id, leg.to.id]).toEqual([a.place.id, b.place.id]);
      // 떠나는 시각 = 도착 시각 + 머무는 시간, 다음 장소 도착 = 떠나는 시각 + 이동 시간
      expect(toMinutes(leg.depart)).toBe(toMinutes(a.time) + a.minutes);
      expect(toMinutes(leg.arrive)).toBe(toMinutes(leg.depart) + leg.minutes);
    });
  });

  it("합계: 이동 시간 + 머무는 시간 = 출발부터 끝까지", () => {
    const course = buildCourse(places, opts({ duration: "하루", area: "동부" }));
    const sum = summarizeCourse(course);
    expect(sum.driveMinutes + sum.stayMinutes).toBe(toMinutes(course.endTime) - toMinutes(course.stops[0].time));
    expect(sum.driveKm).toBeGreaterThan(0);
  });

  it("빈 코스면 구간도 합계도 0", () => {
    expect(summarizeCourse({ stops: [], endTime: "09:00", basis: "straight" })).toEqual({ legs: [], driveMinutes: 0, driveKm: 0, stayMinutes: 0 });
  });
});

describe("formatDuration · toMinutes · kakaoRouteUrl", () => {
  it("분을 읽기 쉽게", () => {
    expect([formatDuration(40), formatDuration(60), formatDuration(90), formatDuration(130)]).toEqual(["40분", "1시간", "1시간 30분", "2시간 10분"]);
  });
  it("시각 글자 → 분", () => {
    expect(toMinutes("09:30")).toBe(570);
  });
  it("길찾기 주소에 출발·도착 이름과 좌표가 들어간다", () => {
    const [a, b] = places;
    const url = kakaoRouteUrl(a, b);
    expect(url.startsWith("https://map.kakao.com/link/from/")).toBe(true);
    expect(url).toContain(`${encodeURIComponent(b.title)},${b.lat},${b.lng}`);
  });
});

describe("applyRoadLegs (실제 도로 거리·시간으로 바꾸기)", () => {
  const course = buildCourse(places, opts({ duration: "하루", area: "동부" }));
  const legsFor = (km: number, minutes: number) =>
    course.stops.slice(1).map((s, i) => ({ from_id: course.stops[i].place.id, to_id: s.place.id, km, minutes }));

  it("도로 시간은 5분 단위로 올리고 최소 5분", () => {
    expect([roadMoveMinutes(0), roadMoveMinutes(2), roadMoveMinutes(11), roadMoveMinutes(30)]).toEqual([5, 5, 15, 30]);
  });

  it("거리·시간을 바꾸고 시각을 다시 계산한다 (출발 시각·머무는 시간은 그대로)", () => {
    const road = applyRoadLegs(course, legsFor(24.5, 28));
    expect(road.basis).toBe("road");
    expect(road.stops[0].time).toBe(course.stops[0].time);
    expect(road.stops[0].next).toEqual({ km: 24.5, minutes: 30 });
    road.stops.slice(1).forEach((s, i) => {
      const prev = road.stops[i];
      expect(toMinutes(s.time)).toBe(toMinutes(prev.time) + prev.minutes + prev.next!.minutes);
      expect(s.minutes).toBe(course.stops[i + 1].minutes);
    });
    const sum = summarizeCourse(road);
    expect(sum.driveKm).toBe(Math.round(24.5 * road.stops.length * 10 - 245) / 10);
  });

  it("구간이 코스와 맞지 않으면(코스가 그새 바뀜) 원래 코스 그대로", () => {
    const wrong = legsFor(1, 1).reverse();
    expect(applyRoadLegs(course, wrong)).toBe(course);
    expect(applyRoadLegs(course, legsFor(1, 1).slice(1))).toBe(course);
  });
});
