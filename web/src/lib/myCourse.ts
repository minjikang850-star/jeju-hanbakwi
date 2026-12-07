// "나만의 바당길 만들기" 계산. 화면 없이 테스트할 수 있게 순수 함수만 둡니다.
// 사용자가 고른 장소 번호(ids)를 들르는 순서대로 들고 있고, 거리·시간은 lib/course.ts 의 계산을 그대로 씁니다.
import { matchesQuery, type CoastKind, type CoastPlace } from "./coast";
import { applyRoadLegs, distanceKm, formatTime, moveMinutes, START_MINUTES, type Course, type CourseStop, type RoadLeg, type TravelMode } from "./course";

/** 서버에 저장한 바당길 (docs/api.md 의 GET /me/courses) */
export type MyCourse = { id: number; title: string; place_ids: number[]; created_at: string };

/** 한 코스에 넣을 수 있는 곳 수. 서버의 도로 경로(GET /coast/route)가 10곳까지라 맞춥니다. */
export const MY_COURSE_MAX = 10;
export const MY_TITLE_MAX = 40;

/** 머무는 시간 어림(분). 예상 소요시간 = 이동 + 머무는 시간 */
export const STAY_MINUTES: Record<CoastKind, number> = { 해변: 60, "해안 명소": 60, 포구: 40, 맛집: 60 };

/**
 * 시간표 다듬기: 출발 시각(자정부터 분)과 장소마다 바꾼 머무는 시간(장소 번호 → 분).
 * 바꾸지 않은 곳은 STAY_MINUTES 어림을 씁니다. 이 화면에서만 쓰고 서버에는 저장하지 않습니다.
 */
export type Timetable = { start: number; stays: Record<number, number> };
export const DEFAULT_TIMETABLE: Timetable = { start: START_MINUTES, stays: {} };
/** 출발 시각 고르기: 오전 6시 ~ 오후 2시, 30분 간격 */
export const START_CHOICES = Array.from({ length: 17 }, (_, i) => 6 * 60 + i * 30);
/** 머무는 시간 고르기(분) */
export const STAY_CHOICES = [20, 30, 40, 60, 90, 120, 180];

export function stayOf(place: CoastPlace, timetable: Timetable): number {
  return timetable.stays[place.id] ?? STAY_MINUTES[place.kind];
}

/** 한 곳의 머무는 시간을 바꿉니다. 종류별 어림과 같으면 바꾼 기록을 지웁니다. */
export function setStay(timetable: Timetable, place: CoastPlace, minutes: number): Timetable {
  const stays = { ...timetable.stays };
  if (minutes === STAY_MINUTES[place.kind]) delete stays[place.id];
  else stays[place.id] = minutes;
  return { ...timetable, stays };
}

/** 끝에 더합니다. 이미 있거나 꽉 찼으면 그대로. */
export function addStop(ids: number[], id: number): number[] {
  if (ids.includes(id) || ids.length >= MY_COURSE_MAX) return ids;
  return [...ids, id];
}

export function removeStop(ids: number[], id: number): number[] {
  return ids.filter((x) => x !== id);
}

/** index 번째를 앞(-1)이나 뒤(+1)로 한 칸 옮깁니다. 끝이면 그대로. */
export function moveStop(ids: number[], index: number, dir: -1 | 1): number[] {
  const to = index + dir;
  if (index < 0 || index >= ids.length || to < 0 || to >= ids.length) return ids;
  const next = [...ids];
  [next[index], next[to]] = [next[to], next[index]];
  return next;
}

/** 들르는 순서대로 이은 직선 거리 합(km). 없는 번호는 건너뜀 */
export function pathKm(places: CoastPlace[], ids: number[]): number {
  const byId = new Map(places.map((p) => [p.id, p]));
  const route = ids.map((id) => byId.get(id)).filter((p): p is CoastPlace => p !== undefined);
  let km = 0;
  for (let i = 1; i < route.length; i++) km += distanceKm(route[i - 1], route[i]);
  return Math.round(km * 10) / 10;
}

/**
 * "가까운 순서로 정리": 첫 장소(출발)는 그대로 두고, 나머지를 직선 거리 합이 짧아지게 바꿉니다.
 * 1) 지금 자리에서 가장 가까운 곳을 차례로 고르고(가까운 이웃), 2) 두 구간을 뒤집어 더 짧아지면 바꾸기(2-opt)를 되풀이합니다.
 * 10곳 이하라 금방 끝나고, 결과가 원래보다 길면 원래 순서를 그대로 돌려줍니다.
 */
export function sortNearest(places: CoastPlace[], ids: number[]): number[] {
  if (ids.length < 3) return ids;
  const byId = new Map(places.map((p) => [p.id, p]));
  if (ids.some((id) => !byId.has(id))) return ids;
  const d = (x: number, y: number) => distanceKm(byId.get(x)!, byId.get(y)!);

  // 1) 가까운 이웃
  const order = [ids[0]];
  const left = ids.slice(1);
  while (left.length > 0) {
    const here = order[order.length - 1];
    let best = 0;
    for (let i = 1; i < left.length; i++) if (d(here, left[i]) < d(here, left[best])) best = i;
    order.push(...left.splice(best, 1));
  }

  // 2) 2-opt: i..j 구간을 뒤집어 짧아지면 바꿈 (출발점 0 은 고정, 끝은 열려 있음)
  let improved = true;
  while (improved) {
    improved = false;
    for (let i = 1; i < order.length - 1; i++) {
      for (let j = i + 1; j < order.length; j++) {
        const before = d(order[i - 1], order[i]) + (j + 1 < order.length ? d(order[j], order[j + 1]) : 0);
        const after = d(order[i - 1], order[j]) + (j + 1 < order.length ? d(order[i], order[j + 1]) : 0);
        if (after < before - 0.05) {
          order.splice(i, j - i + 1, ...order.slice(i, j + 1).reverse());
          improved = true;
        }
      }
    }
  }
  return pathKm(places, order) < pathKm(places, ids) ? order : ids;
}

/**
 * 고른 순서대로 일정을 만듭니다. 시간표(출발 시각 · 머무는 시간)를 따르고, 기본은 오전 9시 출발 · 장소마다 STAY_MINUTES 머묾.
 * 이동은 직선 어림(moveMinutes)이고, 도로 구간(legs)이 순서와 맞으면 실제 도로 값으로 바꿉니다.
 */
export function buildMyCourse(
  places: CoastPlace[],
  ids: number[],
  legs: RoadLeg[] | null = null,
  mode: TravelMode = "car",
  timetable: Timetable = DEFAULT_TIMETABLE,
): Course {
  const byId = new Map(places.map((p) => [p.id, p]));
  const picked = ids.map((id) => byId.get(id)).filter((p): p is CoastPlace => Boolean(p));
  let clock = timetable.start;
  const stops: CourseStop[] = picked.map((place, i) => {
    const after = picked[i + 1];
    const km = after ? distanceKm(place, after) : 0;
    const next = after ? { km, minutes: moveMinutes(km, mode) } : null;
    const stay = stayOf(place, timetable);
    const stop: CourseStop = { time: formatTime(clock), label: place.kind, minutes: stay, place, next };
    clock += stay + (next?.minutes ?? 0);
    return stop;
  });
  const course: Course = { stops, endTime: formatTime(clock), basis: "straight" };
  return legs ? applyRoadLegs(course, legs) : course;
}

/** 공유 링크의 ?ids=1,7,78&title=… 를 읽습니다. 없는 번호·겹친 번호는 빼고 MY_COURSE_MAX 곳까지. */
export function parseShared(search: string, places: CoastPlace[]): { ids: number[]; title: string } {
  const params = new URLSearchParams(search);
  const known = new Set(places.map((p) => p.id));
  let ids: number[] = [];
  for (const part of (params.get("ids") ?? "").split(",")) {
    const id = Number(part);
    if (part.trim() !== "" && Number.isInteger(id) && known.has(id)) ids = addStop(ids, id);
  }
  return { ids, title: (params.get("title") ?? "").trim().slice(0, MY_TITLE_MAX) };
}

/** 장소 상세의 "나만의 바당길에 추가하기" 가 붙이는 ?add=7 — 만들던 코스(loadDraft)에 그 곳을 더합니다. 없는 번호면 null */
export function parseAdd(search: string, places: CoastPlace[]): number | null {
  const id = Number(new URLSearchParams(search).get("add"));
  return Number.isInteger(id) && places.some((p) => p.id === id) ? id : null;
}

// 만들던 코스(장소 번호만)를 이 브라우저에 둡니다. 장소 상세에서 "추가하기"로 넘어와도 앞서 고른 곳이 남도록.
// 개인정보가 아닌 장소 번호뿐이고, 저장소는 인자로 받아 테스트에서 가짜를 넣습니다. (lib/aiKey.ts 와 같은 방식)
export type DraftStorage = Pick<Storage, "getItem" | "setItem">;
export const MY_DRAFT_STORAGE = "jeju-hanbakwi:my-course-draft";

/** 만들던 코스를 읽습니다. 없는 번호 · 겹친 번호 · 10곳 넘는 것은 빼고, 읽을 수 없으면 빈 코스 */
export function loadDraft(storage: DraftStorage, places: CoastPlace[]): number[] {
  try {
    const raw: unknown = JSON.parse(storage.getItem(MY_DRAFT_STORAGE) ?? "[]");
    if (!Array.isArray(raw)) return [];
    const known = new Set(places.map((p) => p.id));
    return raw.reduce<number[]>((ids, id) => (Number.isInteger(id) && known.has(id) ? addStop(ids, id) : ids), []);
  } catch {
    return [];
  }
}

/** 만들던 코스를 둡니다. 저장소를 쓸 수 없으면(사생활 보호 모드 등) 조용히 넘어갑니다 — 주소(?ids=)에도 남아 있음 */
export function saveDraft(storage: DraftStorage, ids: number[]): void {
  try {
    storage.setItem(MY_DRAFT_STORAGE, JSON.stringify(ids));
  } catch {
    // 저장 못 해도 화면은 그대로 씁니다.
  }
}

/** 공유 링크의 뒷부분 "/coast/my?ids=1,7,78&title=…" (앞에 사이트 주소를 붙여 씀) */
export function sharePath(ids: number[], title: string): string {
  const params = new URLSearchParams();
  if (ids.length > 0) params.set("ids", ids.join(","));
  if (title.trim()) params.set("title", title.trim());
  const query = params.toString().replace(/%2C/g, ","); // 쉼표는 그대로 두어 링크를 읽기 쉽게
  return query ? `/coast/my?${query}` : "/coast/my";
}

/** 장소 찾기 칸: 이름·동네·종류·태그로 찾아 limit 곳까지. 빈 칸이면 아무것도 보여 주지 않습니다. */
export function searchPlaces(places: CoastPlace[], query: string, limit = 8): CoastPlace[] {
  if (!query.trim()) return [];
  return places.filter((p) => matchesQuery(p, query)).slice(0, limit);
}
