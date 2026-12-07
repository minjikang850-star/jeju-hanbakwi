// 추천 코스 공유 링크. 코스는 화면에서 조건(시간·권역·취향·해시태그·동행·몇 번째·이동수단)으로 짜므로,
// 장소 목록 대신 그 조건을 주소에 담습니다. 받은 사람의 화면이 같은 조건으로 같은 코스를 다시 짭니다.
// 앱(lib/logic/course_share.dart)도 같은 주소를 만듭니다.
import { COAST_AREAS, type CoastArea } from "./coast";
import { COMPANIONS, DURATIONS, TASTES, TRAVEL_MODES, type Companion, type Duration, type TasteKey, type TravelMode } from "./course";

export type CourseShare = {
  duration: Duration;
  area: CoastArea;
  tastes: TasteKey[];
  picked: string[];
  companion: Companion | null;
  variant: number;
  mode: TravelMode;
};

export const COURSE_SHARE_DEFAULTS: CourseShare = {
  duration: "하루",
  area: "동부",
  tastes: [],
  picked: [],
  companion: null,
  variant: 0,
  mode: "car",
};

const TASTE_KEYS: string[] = [...TASTES.map((t) => t.key), "etc"];
const MAX_TAGS = 20; // 이상한 긴 주소를 막는 상한
const MAX_VARIANT = 999;

/** 조건 → /coast/course?d=하루&a=서부&t=view,food&tag=노을,카페&w=연인과&v=1&m=walk. 기본값인 조건은 빼서 주소를 짧게 */
export function courseSharePath(s: CourseShare): string {
  const params = new URLSearchParams();
  const d = COURSE_SHARE_DEFAULTS;
  if (s.duration !== d.duration) params.set("d", s.duration);
  if (s.area !== d.area) params.set("a", s.area);
  if (s.tastes.length > 0) params.set("t", s.tastes.join(","));
  if (s.picked.length > 0) params.set("tag", s.picked.join(","));
  if (s.companion) params.set("w", s.companion);
  if (s.variant > 0) params.set("v", String(s.variant));
  if (s.mode !== d.mode) params.set("m", s.mode);
  const query = params.toString().replace(/%2C/g, ","); // 쉼표는 그대로 두어 링크를 읽기 쉽게
  return query ? `/coast/course?${query}` : "/coast/course";
}

const oneOf = <T extends string>(list: readonly T[], v: string | null): T | null =>
  v !== null && (list as readonly string[]).includes(v) ? (v as T) : null;

const listOf = (v: string | null): string[] => {
  const out: string[] = [];
  for (const part of (v ?? "").split(",")) {
    const t = part.trim();
    if (t && !out.includes(t)) out.push(t);
  }
  return out.slice(0, MAX_TAGS);
};

/** 주소의 ?뒤 → 조건. 모르는 값은 버리고 기본값을 씁니다 (손으로 고친 주소에도 화면이 죽지 않게) */
export function parseCourseShare(search: string): CourseShare {
  const p = new URLSearchParams(search);
  const d = COURSE_SHARE_DEFAULTS;
  const variant = Number(p.get("v"));
  return {
    duration: oneOf(DURATIONS, p.get("d")) ?? d.duration,
    area: oneOf(COAST_AREAS, p.get("a")) ?? d.area,
    tastes: listOf(p.get("t")).filter((k) => TASTE_KEYS.includes(k)) as TasteKey[],
    picked: listOf(p.get("tag")),
    companion: oneOf(COMPANIONS, p.get("w")),
    variant: Number.isInteger(variant) && variant > 0 ? Math.min(variant, MAX_VARIANT) : 0,
    mode: oneOf(TRAVEL_MODES, p.get("m")) ?? d.mode,
  };
}
