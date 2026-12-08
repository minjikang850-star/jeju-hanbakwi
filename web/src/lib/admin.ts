// 관리자: 해안·포구 관리 화면(/admin)의 계산. 화면 없이 테스트할 수 있게 순수 함수만 둡니다.
// 서버 주소와 규칙은 docs/api.md 의 "관리자: 해안·포구 관리 (/admin)".
import { COAST_AREAS, COAST_KINDS, type CoastArea, type CoastKind } from "./coast";

/** 서버의 AdminPlace (GET /admin/places 의 items 하나) */
export type AdminPlace = {
  id: number;
  title: string;
  kind: CoastKind;
  area: CoastArea;
  address: string;
  lat: number | null;
  lng: number | null;
  one_liner: string;
  tags: string[];
  image_url: string | null;
  image_credit: string | null;
  image_source_url: string | null;
  hidden: boolean;
  source: string;
  updated_at: string | null;
};

/** 목록 거르기. 빈 값이면 "전체" */
export type AdminFilter = { q: string; area: CoastArea | ""; kind: CoastKind | ""; hidden: "" | "true" | "false" };
export const EMPTY_FILTER: AdminFilter = { q: "", area: "", kind: "", hidden: "" };

/** 입력 칸은 모두 글자로 들고 있다가 보낼 때 바꿉니다. (숫자 칸을 비울 수 있게) */
export type PlaceForm = {
  title: string;
  kind: CoastKind;
  area: CoastArea;
  address: string;
  lat: string;
  lng: string;
  one_liner: string;
  tags: string; // "노을, #산책" 처럼 쉼표로
  image_url: string;
  image_credit: string;
  image_source_url: string;
};

export type PlaceBody = Omit<AdminPlace, "id" | "hidden" | "source" | "updated_at">;

// 서버(schemas.PlaceFields)와 같은 한도. 화면에서 먼저 알려 주고, 마지막 검사는 서버가 합니다.
export const LIMITS = { title: 40, address: 120, oneLiner: 80, tags: 10, tag: 20 } as const;

export const EMPTY_FORM: PlaceForm = {
  title: "", kind: COAST_KINDS[0], area: COAST_AREAS[0], address: "", lat: "", lng: "",
  one_liner: "", tags: "", image_url: "", image_credit: "", image_source_url: "",
};

export function toForm(place: AdminPlace): PlaceForm {
  return {
    title: place.title,
    kind: place.kind,
    area: place.area,
    address: place.address,
    lat: place.lat === null ? "" : String(place.lat),
    lng: place.lng === null ? "" : String(place.lng),
    one_liner: place.one_liner,
    tags: place.tags.join(", "),
    image_url: place.image_url ?? "",
    image_credit: place.image_credit ?? "",
    image_source_url: place.image_source_url ?? "",
  };
}

/** "노을, #산책, 노을" → ["노을", "산책"] (# 떼고, 빈 것 빼고, 겹치면 한 번) */
export function parseTags(text: string): string[] {
  const tags = text.split(",").map((t) => t.trim().replace(/^#+/, "").trim()).filter(Boolean);
  return [...new Set(tags)];
}

function parseCoord(text: string, min: number, max: number): number | null | "bad" {
  if (!text.trim()) return null;
  const n = Number(text.trim());
  return Number.isFinite(n) && n >= min && n <= max ? n : "bad";
}

const HTTPS = /^https:\/\/.+/;

/** 입력 → 서버에 보낼 본문. 틀린 칸이 있으면 { errors } (칸 이름 → 안내 글) */
export function formToBody(form: PlaceForm): { body: PlaceBody } | { errors: Partial<Record<keyof PlaceForm, string>> } {
  const errors: Partial<Record<keyof PlaceForm, string>> = {};
  const title = form.title.trim();
  if (!title) errors.title = "이름을 적어 주세요.";
  else if (title.length > LIMITS.title) errors.title = `이름은 ${LIMITS.title}글자까지예요.`;
  if (form.address.trim().length > LIMITS.address) errors.address = `주소는 ${LIMITS.address}글자까지예요.`;
  if (form.one_liner.trim().length > LIMITS.oneLiner) errors.one_liner = `한 줄 소개는 ${LIMITS.oneLiner}글자까지예요.`;
  const lat = parseCoord(form.lat, 33, 34);
  const lng = parseCoord(form.lng, 126, 127);
  if (lat === "bad") errors.lat = "위도는 33~34 사이 숫자예요. (제주)";
  if (lng === "bad") errors.lng = "경도는 126~127 사이 숫자예요. (제주)";
  const tags = parseTags(form.tags);
  if (tags.length > LIMITS.tags) errors.tags = `해시태그는 ${LIMITS.tags}개까지예요.`;
  else if (tags.some((t) => t.length > LIMITS.tag)) errors.tags = `해시태그 하나는 ${LIMITS.tag}글자까지예요.`;
  for (const key of ["image_url", "image_source_url"] as const) {
    if (form[key].trim() && !HTTPS.test(form[key].trim())) errors[key] = "https:// 로 시작하는 주소만 넣을 수 있어요.";
  }
  if (Object.keys(errors).length > 0) return { errors };
  return {
    body: {
      title,
      kind: form.kind,
      area: form.area,
      address: form.address.trim(),
      lat: lat as number | null,
      lng: lng as number | null,
      one_liner: form.one_liner.trim(),
      tags,
      image_url: form.image_url.trim() || null,
      image_credit: form.image_credit.trim() || null,
      image_source_url: form.image_source_url.trim() || null,
    },
  };
}

/** 고치기(PATCH)는 바뀐 칸만 보냅니다. 바뀐 것이 없으면 빈 객체 */
export function changedFields(before: AdminPlace, body: PlaceBody): Partial<PlaceBody> {
  const changes: Partial<PlaceBody> = {};
  for (const key of Object.keys(body) as (keyof PlaceBody)[]) {
    if (JSON.stringify(body[key]) !== JSON.stringify(before[key])) {
      (changes as Record<string, unknown>)[key] = body[key];
    }
  }
  return changes;
}

/** 목록에서 한 곳을 고친 값으로 바꿉니다. (숨김을 걸러 보고 있으면 맞지 않게 된 곳은 뺌) */
export function replacePlace(list: AdminPlace[], place: AdminPlace, filter: AdminFilter): AdminPlace[] {
  const fits = filter.hidden === "" || String(place.hidden) === filter.hidden;
  return fits ? list.map((p) => (p.id === place.id ? place : p)) : list.filter((p) => p.id !== place.id);
}
