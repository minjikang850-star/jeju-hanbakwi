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
  혼자: { sights: ["산책", "일출", "지질"], meals: ["국수"] },
  친구와: { sights: ["서핑", "배 타기", "해수욕"], meals: ["회"] },
  연인과: { sights: ["노을", "산책"], meals: ["카페"] },
  "아이와 가족": { sights: ["해수욕", "배 타기", "해녀"], meals: ["버거·분식", "해산물"] },
  부모님과: { sights: ["산책", "배 타기", "노을"], meals: ["회", "해산물"] },
};

// 취향. 해시태그가 너무 많아서 먼저 큰 취향을 고르고, 그 아래 자세한 해시태그를 여러 개 고릅니다.
// tags 는 coast-sample.json · DB 의 태그와 같은 낱말. 데이터에 없는 태그는 화면에 나오지 않습니다(tasteGroups).
// "맛집" 태그는 모든 식당에 붙어 있어 고르는 뜻이 없으므로 넣지 않습니다.
export const TASTES = [
  { key: "play", label: "바다 놀이", hint: "물놀이 · 배 타기", tags: ["해수욕", "물가 체험", "스노클링", "카약", "서핑", "배·물 체험", "배 타기"] },
  { key: "view", label: "풍경 · 사진", hint: "절경 · 일출 · 노을", tags: ["지질·풍경", "지질", "일출·일몰", "일출", "노을", "드라이브"] },
  { key: "walk", label: "걷기 · 이야기", hint: "산책 · 포구 · 해녀", tags: ["산책", "생태", "이야기", "해녀", "포구"] },
  {
    key: "food",
    label: "맛집 · 카페",
    hint: "회 · 해산물 · 카페",
    tags: ["카페", "베이커리", "회", "해산물", "갈치", "한식", "흑돼지·고기", "국수", "해장국", "버거·분식", "양식", "일식", "중식"],
  },
] as const;
export type TasteKey = (typeof TASTES)[number]["key"] | "etc";
export type TasteGroup = { key: TasteKey; label: string; hint: string; tags: string[] };

/** 고르는 뜻이 없는 태그 (모든 식당에 붙음) */
const IGNORED_TAGS = ["맛집"];

/**
 * 데이터에 있는 태그(available, 많이 쓰인 순)를 취향별로 나눕니다. 각 취향 안의 순서는 available 순서를 따릅니다.
 * 어느 취향에도 없는 태그(관리자가 새로 붙인 태그 등)는 "그 밖에" 묶음으로 — 고를 수 없는 태그가 생기지 않게.
 */
export function tasteGroups(available: string[]): TasteGroup[] {
  const known = new Set<string>(TASTES.flatMap((t) => t.tags));
  const groups: TasteGroup[] = TASTES.map((t) => ({
    key: t.key,
    label: t.label,
    hint: t.hint,
    tags: available.filter((tag) => (t.tags as readonly string[]).includes(tag)),
  })).filter((g) => g.tags.length > 0);
  const rest = available.filter((tag) => !known.has(tag) && !IGNORED_TAGS.includes(tag));
  if (rest.length > 0) groups.push({ key: "etc", label: "그 밖에", hint: "다른 해시태그", tags: rest });
  return groups;
}

/**
 * 코스에 쓸 태그. 고른 해시태그 + 해시태그를 하나도 고르지 않은 취향은 그 취향의 태그 전부.
 * (취향만 골라도 코스가 그 취향을 따르게)
 */
export function effectiveTags(groups: TasteGroup[], tastes: TasteKey[], picked: string[]): string[] {
  const result = new Set(picked);
  for (const g of groups) {
    if (!tastes.includes(g.key)) continue;
    if (!g.tags.some((t) => picked.includes(t))) g.tags.forEach((t) => result.add(t));
  }
  return [...result];
}

/** 코스 제목 아래 한 줄: 고른 해시태그(#노을 #서핑)와, 해시태그 없이 고른 취향 이름. 아무것도 없으면 빈 글자 */
export function tasteSummary(groups: TasteGroup[], tastes: TasteKey[], picked: string[]): string {
  const parts = picked.map((t) => `#${t}`);
  for (const g of groups) {
    if (tastes.includes(g.key) && !g.tags.some((t) => picked.includes(t))) parts.push(g.label);
  }
  return parts.join(" · ");
}

// 식사는 원래 바로 앞 장소에서 가장 가까운 곳인데, 이 거리(km) 안에 동행에게 맞는 곳이 있으면 그곳으로 갑니다.
// 맞는 곳을 찾느라 너무 멀리 돌아가지 않게 하려는 한도입니다.
export const MEAL_DETOUR_KM = 8;

export const START_MINUTES = 9 * 60; // 오전 9시 출발

/** 이동수단. 서버 GET /coast/route?mode= 와 같은 값 (자차 · 대중교통 · 도보) */
export const TRAVEL_MODES = ["car", "transit", "walk"] as const;
export type TravelMode = (typeof TRAVEL_MODES)[number];

/**
 * 이동 시간 어림값(분, 직선거리로). 실제 길은 직선보다 30%쯤 길다고 보고 10분 단위로 올립니다.
 * 아무리 가까워도 주차·걷기에 10분은 잡습니다.
 * - 자차: 시속 40km
 * - 도보: 시속 4km
 * - 대중교통: 버스 시속 20km + 기다리기 10분, 1km 이하는 걸어서 (서버 services/road_route.py 와 같은 어림)
 */
export function moveMinutes(km: number, mode: TravelMode = "car"): number {
  const roadKm = km * 1.3;
  const walk = (roadKm / 4) * 60;
  const raw = mode === "car" ? (roadKm / 40) * 60 : mode === "walk" || roadKm <= 1 ? walk : (roadKm / 20) * 60 + 10;
  return Math.max(10, Math.ceil(raw / 10) * 10);
}

export type CourseOptions = {
  duration: Duration;
  area: CoastArea;
  tags: string[]; // 고른 해시태그들 (effectiveTags). 비어 있으면 거르지 않음
  companion: Companion | null;
  variant: number;
  mode?: TravelMode; // 없으면 자차
};
export type CourseStop = {
  time: string;
  label: string;
  minutes: number;
  place: CoastPlace;
  next: { km: number; minutes: number } | null; // 다음 장소까지 (마지막 장소는 null)
};
/** basis: 거리·시간의 근거. straight = 직선 어림, road = 실제 도로(서버 GET /coast/route) */
export type Course = { stops: CourseStop[]; endTime: string; basis: "straight" | "road" };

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
 * 틀에 맞는 후보 중 하나를 고릅니다. 직접 고른 해시태그를 가장 먼저, 그다음 동행에게 맞는 태그를 따르고,
 * variant 로 차례를 돌립니다. 해시태그를 여럿 골랐으면 아직 코스에 없는 태그(covered 에 없는)의 곳을 먼저 골라
 * 고른 태그가 골고루 들어가게 합니다.
 */
function pick(candidates: CoastPlace[], tags: string[], covered: Set<string>, companion: Companion | null, turn: number): CoastPlace | null {
  if (candidates.length === 0) return null;
  let pool = tags.length > 0 ? narrow(candidates, tags) : candidates;
  pool = narrow(
    pool,
    tags.filter((t) => !covered.has(t)),
  );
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
  const covered = new Set<string>(); // 이미 코스에 들어간 태그 (여러 태그를 골고루 넣기 위해)

  // 1) 구경할 곳(식사가 아닌 칸)을 먼저 고릅니다.
  const sights: { slot: Slot; place: CoastPlace }[] = [];
  slots.forEach((slot, i) => {
    if (slot.meal) return;
    for (const kind of slot.kinds) {
      const place = pick(inArea.filter((p) => p.kind === kind && !used.has(p.id)), opts.tags, covered, opts.companion, opts.variant + i);
      if (place) {
        used.add(place.id);
        place.tags.forEach((t) => covered.add(t));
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
    // 고른 해시태그에 맛집 태그(#카페 · #회 …)가 있으면 그 맛집 중에서 — 점심 · 저녁이 아직 안 들어간 태그를 먼저.
    // 맞는 곳이 없으면 모든 맛집에서.
    const allMeals = inArea.filter((p) => p.kind === "맛집" && !used.has(p.id));
    const liked = narrow(allMeals, opts.tags);
    const meals = narrow(
      liked,
      opts.tags.filter((t) => !covered.has(t)),
    );
    const meal = pickMeal(meals, chosen.at(-1)?.place, opts.companion);
    if (meal) {
      used.add(meal.id);
      meal.tags.forEach((t) => covered.add(t));
      chosen.push({ place: meal, stay: slot.stay, label: slot.meal });
    }
  }

  // 4) 출발 시각부터 머무는 시간 + 이동 시간을 더해 시각을 붙입니다.
  let clock = START_MINUTES;
  const stops = chosen.map((c, i) => {
    const after = chosen[i + 1];
    const km = after ? distanceKm(c.place, after.place) : 0;
    const next = after ? { km, minutes: moveMinutes(km, opts.mode) } : null;
    const stop: CourseStop = { time: formatTime(clock), label: c.label, minutes: c.stay, place: c.place, next };
    clock += c.stay + (next?.minutes ?? 0);
    return stop;
  });

  return { stops, endTime: formatTime(clock), basis: "straight" };
}

/** 서버가 준 도로 구간 (docs/api.md 의 GET /coast/route 의 legs) */
export type RoadLeg = { from_id: number; to_id: number; km: number; minutes: number };

/**
 * 도로 시간(분) → 일정에 쓰는 이동 시간. 5분 단위로 올리고 최소 5분.
 * 도로 시간에는 신호·주차가 빠져 있어서 조금 넉넉하게 잡습니다.
 */
export function roadMoveMinutes(minutes: number): number {
  return Math.max(5, Math.ceil(minutes / 5) * 5);
}

/**
 * 직선 어림으로 짠 코스에 실제 도로 거리·시간을 끼우고 시각을 다시 계산합니다.
 * 구간이 코스와 맞지 않으면(코스가 그새 바뀐 경우) 원래 코스를 그대로 돌려줍니다.
 */
export function applyRoadLegs(course: Course, legs: RoadLeg[]): Course {
  const { stops } = course;
  const fits =
    legs.length === stops.length - 1 &&
    legs.every((leg, i) => leg.from_id === stops[i].place.id && leg.to_id === stops[i + 1].place.id);
  if (stops.length === 0 || !fits) return course;

  let clock = toMinutes(stops[0].time);
  const updated = stops.map((s, i) => {
    const leg = legs[i];
    const next = leg ? { km: leg.km, minutes: roadMoveMinutes(leg.minutes) } : null;
    const stop: CourseStop = { ...s, time: formatTime(clock), next };
    clock += s.minutes + (next?.minutes ?? 0);
    return stop;
  });
  return { stops: updated, endTime: formatTime(clock), basis: "road" };
}

/** 한 구간(앞 장소 → 다음 장소). 지도 선 위 글자와 일정 사이 안내에 함께 씁니다. */
export type CourseLeg = {
  from: CoastPlace;
  to: CoastPlace;
  fromNo: number; // 1부터 (지도 번호와 같음)
  toNo: number;
  km: number;
  minutes: number;
  depart: string; // 앞 장소에서 머문 뒤 떠나는 시각
  arrive: string; // 다음 장소에 닿는 시각 (= 다음 장소의 시각)
};

export type CourseSummary = {
  legs: CourseLeg[];
  driveMinutes: number; // 움직이는 시간 합 (고른 이동수단)
  driveKm: number; // 직선거리 합 (소수 첫째 자리)
  stayMinutes: number; // 머무는 시간 합
};

/** 코스 → 구간 목록과 합계. 시각은 buildCourse 가 붙인 시각과 어긋나지 않게 그 값으로 계산합니다. */
export function summarizeCourse(course: Course): CourseSummary {
  const { stops } = course;
  const legs: CourseLeg[] = [];
  stops.forEach((s, i) => {
    const after = stops[i + 1];
    if (!s.next || !after) return;
    legs.push({
      from: s.place,
      to: after.place,
      fromNo: i + 1,
      toNo: i + 2,
      km: s.next.km,
      minutes: s.next.minutes,
      depart: formatTime(toMinutes(s.time) + s.minutes),
      arrive: after.time,
    });
  });
  return {
    legs,
    driveMinutes: legs.reduce((sum, l) => sum + l.minutes, 0),
    driveKm: Math.round(legs.reduce((sum, l) => sum + l.km, 0) * 10) / 10,
    stayMinutes: stops.reduce((sum, s) => sum + s.minutes, 0),
  };
}

/** "09:30" → 570 (자정부터 분) */
export function toMinutes(time: string): number {
  const [h, m] = time.split(":").map(Number);
  return h * 60 + m;
}

/** 90 → "1시간 30분", 40 → "40분", 120 → "2시간" */
export function formatDuration(minutes: number): string {
  const h = Math.floor(minutes / 60);
  const m = minutes % 60;
  if (h === 0) return `${m}분`;
  return m === 0 ? `${h}시간` : `${h}시간 ${m}분`;
}

/** 카카오맵 길찾기 주소 (출발 → 도착). 앱이 아니라 링크만 만들므로 키가 필요 없습니다. */
export function kakaoRouteUrl(from: CoastPlace, to: CoastPlace): string {
  const point = (p: CoastPlace) => `${encodeURIComponent(p.title)},${p.lat},${p.lng}`;
  return `https://map.kakao.com/link/from/${point(from)}/to/${point(to)}`;
}
