// "바다 따라 한 바퀴" 코스를 짜는 순수 함수.
// 정해진 틀(어떤 종류를 몇 분씩)에 권역 안의 장소를 채우고, 섬을 시계 방향으로 도는 순서로 정렬합니다.
import type { CoastArea, CoastKind, CoastPlace } from "./coast";

export const DURATIONS = ["반나절", "하루"] as const;
export type Duration = (typeof DURATIONS)[number];

type Meal = "점심" | "저녁";
type Slot = { kinds: CoastKind[]; stay: number; meal?: Meal };

// 틀: 앞의 종류가 없으면 뒤의 종류로 채웁니다. stay 는 머무는 시간(분)입니다.
const PLANS: Record<Duration, Slot[]> = {
  반나절: [
    { kinds: ["해안 명소", "해변"], stay: 90 },
    { kinds: ["포구"], stay: 60 },
    { kinds: ["맛집"], stay: 60, meal: "점심" },
  ],
  하루: [
    { kinds: ["해안 명소", "해변"], stay: 90 },
    { kinds: ["해변", "해안 명소"], stay: 60 },
    { kinds: ["맛집"], stay: 60, meal: "점심" },
    { kinds: ["해안 명소", "해변"], stay: 90 },
    { kinds: ["포구"], stay: 60 },
    { kinds: ["맛집"], stay: 90, meal: "저녁" },
  ],
};

// 누구와 가는지. 고르면 그 사람들이 좋아할 만한 태그가 있는 곳을 먼저 씁니다. (고르지 않아도 됨)
export const COMPANIONS = ["혼자", "친구와", "연인과", "아이와 가족", "부모님과"] as const;
export type Companion = (typeof COMPANIONS)[number];

// sights: 구경할 곳에서 먼저 고를 태그 / meals: 식사할 곳에서 먼저 고를 태그
// 태그를 더 붙이고 싶으면 coast-sample.json 의 tags 와 같은 낱말을 씁니다.
export const COMPANION_PREFS: Record<Companion, { sights: string[]; meals: string[] }> = {
  혼자: { sights: ["산책", "일출", "지질"], meals: ["시장"] },
  친구와: { sights: ["서핑", "배 타기", "해수욕"], meals: ["회"] },
  연인과: { sights: ["노을", "산책"], meals: ["카페"] },
  "아이와 가족": { sights: ["해수욕", "배 타기", "해녀"], meals: ["시장", "해산물"] },
  부모님과: { sights: ["산책", "배 타기", "노을"], meals: ["회", "해산물"] },
};

// 식사는 원래 바로 앞 장소에서 가장 가까운 곳인데, 이 거리(km) 안에 동행에게 맞는 곳이 있으면 그곳으로 갑니다.
// 맞는 곳을 찾느라 너무 멀리 돌아가지 않게 하려는 한도입니다.
export const MEAL_DETOUR_KM = 8;

export const START_MINUTES = 9 * 60; // 오전 9시 출발

/**
 * 차로 가는 시간 어림값(분). 실제 길은 직선보다 30%쯤 길고 시속 40km 로 간다고 보고,
 * 10분 단위로 올립니다. 아무리 가까워도 주차·걷기에 10분은 잡습니다.
 */
export function moveMinutes(km: number): number {
  return Math.max(10, Math.ceil(((km * 1.3) / 40) * 6) * 10);
}

export type CourseOptions = {
  duration: Duration;
  area: CoastArea;
  tag: string | null;
  companion: Companion | null;
  variant: number;
};
export type CourseStop = {
  time: string;
  label: string;
  minutes: number;
  place: CoastPlace;
  next: { km: number; minutes: number } | null; // 다음 장소까지 (마지막 장소는 null)
};
export type Course = { stops: CourseStop[]; endTime: string };

/** 분(자정 기준) → "09:00" */
export function formatTime(minutes: number): string {
  const h = Math.floor(minutes / 60) % 24;
  const m = minutes % 60;
  return `${String(h).padStart(2, "0")}:${String(m).padStart(2, "0")}`;
}

/** 두 장소 사이 직선거리(km, 소수 첫째 자리). 실제 길은 이보다 깁니다. */
export function distanceKm(a: CoastPlace, b: CoastPlace): number {
  const rad = Math.PI / 180;
  const dLat = (b.lat - a.lat) * rad;
  const dLng = (b.lng - a.lng) * rad;
  const h = Math.sin(dLat / 2) ** 2 + Math.cos(a.lat * rad) * Math.cos(b.lat * rad) * Math.sin(dLng / 2) ** 2;
  return Math.round(2 * 6371 * Math.asin(Math.sqrt(h)) * 10) / 10;
}

/**
 * 섬 한 바퀴 순서 값. 섬 가운데를 기준으로 제주시(북서)에서 출발해 동부 → 서귀포 → 서부로
 * 시계 방향으로 돌수록 커집니다.
 */
export function loopOrder(p: CoastPlace): number {
  const deg = (Math.atan2(p.lat - 33.38, p.lng - 126.55) * 180) / Math.PI;
  return (150 - deg + 720) % 360;
}

/** 후보 중 태그가 하나라도 맞는 곳만 남깁니다. 하나도 없으면 후보를 그대로 둡니다(코스가 비지 않게). */
function narrow(candidates: CoastPlace[], tags: string[]): CoastPlace[] {
  const matched = candidates.filter((p) => p.tags.some((t) => tags.includes(t)));
  return matched.length > 0 ? matched : candidates;
}

/**
 * 틀에 맞는 후보 중 하나를 고릅니다. 직접 고른 테마 태그를 가장 먼저, 그다음 동행에게 맞는 태그를 따르고,
 * variant 로 차례를 돌립니다.
 */
function pick(candidates: CoastPlace[], tag: string | null, companion: Companion | null, turn: number): CoastPlace | null {
  if (candidates.length === 0) return null;
  let pool = tag ? narrow(candidates, [tag]) : candidates;
  if (companion) pool = narrow(pool, COMPANION_PREFS[companion].sights);
  return pool[turn % pool.length];
}

/** 식사할 곳: 가장 가까운 곳. 단, MEAL_DETOUR_KM 안에 동행에게 맞는 곳이 있으면 그중 가장 가까운 곳. */
export function pickMeal(meals: CoastPlace[], prev: CoastPlace | undefined, companion: Companion | null): CoastPlace | null {
  const near = prev ? [...meals].sort((a, b) => distanceKm(prev, a) - distanceKm(prev, b)) : meals;
  if (companion) {
    const liked = COMPANION_PREFS[companion].meals;
    const fit = near.find((p) => p.tags.some((t) => liked.includes(t)) && (!prev || distanceKm(prev, p) <= MEAL_DETOUR_KM));
    if (fit) return fit;
  }
  return near[0] ?? null;
}

export function buildCourse(places: CoastPlace[], opts: CourseOptions): Course {
  const slots = PLANS[opts.duration];
  const inArea = places.filter((p) => p.area === opts.area);
  const used = new Set<number>();

  // 1) 구경할 곳(식사가 아닌 칸)을 먼저 고릅니다.
  const sights: { slot: Slot; place: CoastPlace }[] = [];
  slots.forEach((slot, i) => {
    if (slot.meal) return;
    for (const kind of slot.kinds) {
      const place = pick(inArea.filter((p) => p.kind === kind && !used.has(p.id)), opts.tag, opts.companion, opts.variant + i);
      if (place) {
        used.add(place.id);
        sights.push({ slot, place });
        break;
      }
    }
  });

  // 2) 고른 곳을 한 바퀴 순서로 정렬해 구경 칸에 차례로 다시 넣습니다. (머무는 시간은 칸을 따릅니다)
  const ordered = sights.map((s) => s.place).sort((a, b) => loopOrder(a) - loopOrder(b));
  const sightSlots = slots.filter((s) => !s.meal).slice(0, ordered.length);

  // 3) 식사 칸은 바로 앞 장소에서 가까운 맛집으로 채웁니다. (동행에게 맞는 곳이 가까이 있으면 그곳)
  const chosen: { place: CoastPlace; stay: number; label: string }[] = [];
  let sightIndex = 0;
  for (const slot of slots) {
    if (!slot.meal) {
      if (sightIndex < ordered.length) {
        chosen.push({ place: ordered[sightIndex], stay: sightSlots[sightIndex].stay, label: ordered[sightIndex].kind });
        sightIndex += 1;
      }
      continue;
    }
    const meals = inArea.filter((p) => p.kind === "맛집" && !used.has(p.id));
    const meal = pickMeal(meals, chosen.at(-1)?.place, opts.companion);
    if (meal) {
      used.add(meal.id);
      chosen.push({ place: meal, stay: slot.stay, label: slot.meal });
    }
  }

  // 4) 출발 시각부터 머무는 시간 + 이동 시간을 더해 시각을 붙입니다.
  let clock = START_MINUTES;
  const stops = chosen.map((c, i) => {
    const after = chosen[i + 1];
    const km = after ? distanceKm(c.place, after.place) : 0;
    const next = after ? { km, minutes: moveMinutes(km) } : null;
    const stop: CourseStop = { time: formatTime(clock), label: c.label, minutes: c.stay, place: c.place, next };
    clock += c.stay + (next?.minutes ?? 0);
    return stop;
  });

  return { stops, endTime: formatTime(clock) };
}
