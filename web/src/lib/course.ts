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

export const START_MINUTES = 9 * 60; // 오전 9시 출발

/**
 * 차로 가는 시간 어림값(분). 실제 길은 직선보다 30%쯤 길고 시속 40km 로 간다고 보고,
 * 10분 단위로 올립니다. 아무리 가까워도 주차·걷기에 10분은 잡습니다.
 */
export function moveMinutes(km: number): number {
  return Math.max(10, Math.ceil(((km * 1.3) / 40) * 6) * 10);
}

export type CourseOptions = { duration: Duration; area: CoastArea; tag: string | null; variant: number };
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

/** 틀에 맞는 후보 중 하나를 고릅니다. 태그가 맞는 곳을 먼저 쓰고, variant 로 차례를 돌립니다. */
function pick(candidates: CoastPlace[], tag: string | null, turn: number): CoastPlace | null {
  if (candidates.length === 0) return null;
  const tagged = tag ? candidates.filter((p) => p.tags.includes(tag)) : [];
  const pool = tagged.length > 0 ? tagged : candidates;
  return pool[turn % pool.length];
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
      const place = pick(inArea.filter((p) => p.kind === kind && !used.has(p.id)), opts.tag, opts.variant + i);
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

  // 3) 식사 칸은 바로 앞 장소에서 가장 가까운 맛집으로 채웁니다.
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
    const prev = chosen.at(-1)?.place;
    const meals = inArea.filter((p) => p.kind === "맛집" && !used.has(p.id));
    const near = prev ? [...meals].sort((a, b) => distanceKm(prev, a) - distanceKm(prev, b)) : meals;
    if (near[0]) {
      used.add(near[0].id);
      chosen.push({ place: near[0], stay: slot.stay, label: slot.meal });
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
