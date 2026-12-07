import { describe, expect, it } from "vitest";
import { loadCoastPlaces } from "./coast";
import { distanceKm, summarizeCourse, toMinutes } from "./course";
import { addStop, buildMyCourse, loadDraft, moveStop, MY_COURSE_MAX, MY_DRAFT_STORAGE, parseAdd, parseShared, pathKm, removeStop, setStay, sortNearest, DEFAULT_TIMETABLE, saveDraft, searchPlaces, sharePath, STAY_MINUTES } from "./myCourse";

const places = loadCoastPlaces();
const [a, b, c] = [places[0], places[6], places[77]];

describe("고르기 · 빼기 · 순서 바꾸기", () => {
  it("끝에 더하고, 같은 곳은 두 번 넣지 않고, 10곳에서 멈춘다", () => {
    expect(addStop([1, 2], 3)).toEqual([1, 2, 3]);
    expect(addStop([1, 2], 2)).toEqual([1, 2]);
    const full = Array.from({ length: MY_COURSE_MAX }, (_, i) => i + 1);
    expect(addStop(full, 99)).toBe(full);
  });
  it("빼기", () => {
    expect(removeStop([1, 2, 3], 2)).toEqual([1, 3]);
  });
  it("한 칸 앞·뒤로 옮기고, 끝이면 그대로", () => {
    expect(moveStop([1, 2, 3], 2, -1)).toEqual([1, 3, 2]);
    expect(moveStop([1, 2, 3], 0, 1)).toEqual([2, 1, 3]);
    expect(moveStop([1, 2, 3], 0, -1)).toEqual([1, 2, 3]);
    expect(moveStop([1, 2, 3], 2, 1)).toEqual([1, 2, 3]);
  });
});

describe("가까운 순서로 정리 (sortNearest)", () => {
  // 서쪽 → 동쪽으로 늘어선 가짜 장소 5곳 (경도만 다름)
  const line = [126.2, 126.4, 126.6, 126.8, 127.0].map((lng, i) => ({ ...places[0], id: 900 + i, lat: 33.4, lng }));

  it("첫 장소는 그대로, 나머지는 가까운 순서 — 왔다 갔다 하던 길이 짧아진다", () => {
    const zigzag = [900, 904, 901, 903, 902];
    const sorted = sortNearest(line, zigzag);
    expect(sorted).toEqual([900, 901, 902, 903, 904]);
    expect(pathKm(line, sorted)).toBeLessThan(pathKm(line, zigzag));
  });

  it("가운데에서 출발해도 출발점은 지키고, 한쪽을 다 돈 뒤 반대쪽으로", () => {
    const sorted = sortNearest(line, [902, 900, 904, 901, 903]);
    expect(sorted[0]).toBe(902);
    expect(pathKm(line, sorted)).toBeCloseTo(pathKm(line, [902, 901, 900, 903, 904]), 0);
  });

  it("이미 가까운 순서 · 2곳 이하 · 없는 번호면 원래 배열 그대로 (같은 배열)", () => {
    const already = [900, 901, 902, 903];
    expect(sortNearest(line, already)).toBe(already);
    const two = [904, 900];
    expect(sortNearest(line, two)).toBe(two);
    const unknown = [900, 1, 902];
    expect(sortNearest(line, unknown)).toBe(unknown);
  });

  it("실제 데이터 10곳도 원래보다 길어지지 않음", () => {
    const ids = places.slice(0, 10).map((p) => p.id).reverse();
    expect(pathKm(places, sortNearest(places, ids))).toBeLessThanOrEqual(pathKm(places, ids));
  });
});

describe("시간표 다듬기 (출발 시각 · 머무는 시간)", () => {
  it("출발 시각을 바꾸면 모든 도착 시각이 함께 밀린다", () => {
    const base = buildMyCourse(places, [a.id, b.id]);
    const late = buildMyCourse(places, [a.id, b.id], null, "car", { start: 10 * 60 + 30, stays: {} });
    expect(late.stops[0].time).toBe("10:30");
    expect(toMinutes(late.stops[1].time) - toMinutes(base.stops[1].time)).toBe(90);
  });

  it("한 곳만 오래 머무르면 그 뒤만 늦어지고, 어림과 같은 값으로 되돌리면 기록이 지워진다", () => {
    const tt = setStay(DEFAULT_TIMETABLE, a, 120);
    const course = buildMyCourse(places, [a.id, b.id], null, "car", tt);
    const base = buildMyCourse(places, [a.id, b.id]);
    expect(course.stops[0].minutes).toBe(120);
    expect(course.stops[0].time).toBe(base.stops[0].time);
    expect(toMinutes(course.stops[1].time) - toMinutes(base.stops[1].time)).toBe(120 - STAY_MINUTES[a.kind]);
    expect(setStay(tt, a, STAY_MINUTES[a.kind]).stays).toEqual({});
  });

  it("도로 구간을 받아도 바꾼 시간표를 따른다", () => {
    const tt = { start: 8 * 60, stays: { [a.id]: 30 } };
    const legs = [{ from_id: a.id, to_id: b.id, km: 10, minutes: 20 }];
    const course = buildMyCourse(places, [a.id, b.id], legs, "car", tt);
    expect(course.basis).toBe("road");
    expect(course.stops[0].time).toBe("08:00");
    expect(course.stops[0].minutes).toBe(30);
  });
});

describe("buildMyCourse (이동거리 · 예상 소요시간)", () => {
  it("고른 순서 그대로, 9시 출발 · 종류별 머무는 시간 · 직선 어림 이동", () => {
    const course = buildMyCourse(places, [a.id, b.id, c.id]);
    expect(course.stops.map((s) => s.place.id)).toEqual([a.id, b.id, c.id]);
    expect(course.basis).toBe("straight");
    expect(course.stops[0].time).toBe("09:00");
    expect(course.stops[0].next?.km).toBe(distanceKm(a, b));
    expect(course.stops[2].next).toBeNull();
    const sum = summarizeCourse(course);
    const stay = [a, b, c].reduce((t, p) => t + STAY_MINUTES[p.kind], 0);
    expect(sum.stayMinutes).toBe(stay);
    expect(toMinutes(course.endTime) - toMinutes("09:00")).toBe(stay + sum.driveMinutes);
  });
  it("이동수단을 바꾸면 같은 순서로 이동 시간만 달라진다 (도보 > 자차)", () => {
    const car = summarizeCourse(buildMyCourse(places, [a.id, b.id, c.id], null, "car"));
    const walk = summarizeCourse(buildMyCourse(places, [a.id, b.id, c.id], null, "walk"));
    expect(walk.driveKm).toBe(car.driveKm);
    expect(walk.driveMinutes).toBeGreaterThan(car.driveMinutes);
  });
  it("도로 구간이 순서와 맞으면 도로 값으로 바꾼다", () => {
    const legs = [
      { from_id: a.id, to_id: b.id, km: 12.3, minutes: 21 },
      { from_id: b.id, to_id: c.id, km: 40, minutes: 52 },
    ];
    const course = buildMyCourse(places, [a.id, b.id, c.id], legs);
    expect(course.basis).toBe("road");
    expect(summarizeCourse(course).driveKm).toBe(52.3);
    // 순서가 다르면 도로 값을 버리고 직선 어림 그대로
    expect(buildMyCourse(places, [b.id, a.id, c.id], legs).basis).toBe("straight");
  });
  it("없는 번호는 건너뛰고, 빈 코스는 정류장이 없다", () => {
    expect(buildMyCourse(places, [a.id, 99999]).stops).toHaveLength(1);
    expect(buildMyCourse(places, []).stops).toEqual([]);
  });
});

describe("공유 링크", () => {
  it("만든 링크를 다시 읽으면 같은 코스와 제목", () => {
    const path = sharePath([a.id, c.id], " 동쪽 바다 하루 ");
    expect(path).toBe(`/coast/my?ids=${a.id},${c.id}&title=%EB%8F%99%EC%AA%BD+%EB%B0%94%EB%8B%A4+%ED%95%98%EB%A3%A8`);
    expect(parseShared(path.split("?")[1], places)).toEqual({ ids: [a.id, c.id], title: "동쪽 바다 하루" });
  });
  it("없는 번호 · 겹친 번호 · 글자는 빼고 읽는다", () => {
    expect(parseShared(`ids=${a.id},x,99999,${a.id},${b.id}`, places)).toEqual({ ids: [a.id, b.id], title: "" });
    expect(parseShared("", places)).toEqual({ ids: [], title: "" });
    expect(sharePath([], "")).toBe("/coast/my");
  });
});

describe("searchPlaces (장소 찾기)", () => {
  it("빈 칸이면 없음, 이름으로 찾고, limit 곳까지", () => {
    expect(searchPlaces(places, "  ")).toEqual([]);
    expect(searchPlaces(places, a.title).map((p) => p.id)).toContain(a.id);
    expect(searchPlaces(places, "제주", 3).length).toBeLessThanOrEqual(3);
  });
});

describe("만들던 코스 (장소 상세의 \"나만의 바당길에 추가하기\")", () => {
  const memory = () => {
    const box = new Map<string, string>();
    return { getItem: (k: string) => box.get(k) ?? null, setItem: (k: string, v: string) => void box.set(k, v), box };
  };

  it("두었다가 읽고, 없는 번호 · 겹친 번호 · 망가진 값은 뺀다", () => {
    const s = memory();
    expect(loadDraft(s, places)).toEqual([]);
    saveDraft(s, [a.id, b.id]);
    expect(loadDraft(s, places)).toEqual([a.id, b.id]);
    s.setItem(MY_DRAFT_STORAGE, JSON.stringify([a.id, 99999, a.id, "x", b.id]));
    expect(loadDraft(s, places)).toEqual([a.id, b.id]);
    s.setItem(MY_DRAFT_STORAGE, "{망가짐");
    expect(loadDraft(s, places)).toEqual([]);
  });

  it("저장소를 쓸 수 없어도 오류 없이 넘어간다", () => {
    const broken = { getItem: () => { throw new Error("no"); }, setItem: () => { throw new Error("no"); } };
    expect(() => saveDraft(broken, [a.id])).not.toThrow();
    expect(loadDraft(broken, places)).toEqual([]);
  });
});

describe("parseAdd (장소 상세에서 나만의 바당길에 추가하기)", () => {
  it("있는 번호면 그 번호, 없거나 글자면 null", () => {
    expect(parseAdd(`add=${b.id}`, places)).toBe(b.id);
    expect(parseAdd("add=99999", places)).toBeNull();
    expect(parseAdd("add=x", places)).toBeNull();
    expect(parseAdd("", places)).toBeNull();
  });
});
