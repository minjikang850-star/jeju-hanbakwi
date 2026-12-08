// 서버(api/) 를 부르는 곳은 이 파일 하나입니다. 화면·훅은 여기 함수만 씁니다.
// 서버 주소는 .env.local(배포에서는 Vercel 환경변수) 의 NEXT_PUBLIC_API_URL 로 정합니다.
import type { ServerConsent } from "./consent";
import { fromApiCoast, type ApiCoastPlace, type CoastPlace } from "./coast";
import type { RoadLeg, TravelMode } from "./course";
import type { ChatQuota, ChatReply, ChatTurn, KeyCheck } from "./chat";
import type { SunTimes, TravelInfo } from "./place";
import { fromApiToday, type ApiTodayPick, type TodayPick } from "./today";
import type { MyCourse } from "./myCourse";
import type { SeaState } from "./sea";
import type { AdminFilter, AdminPlace, PlaceBody } from "./admin";
import { collectPages, pageQuery, type Page } from "./paging";

const API_URL = (process.env.NEXT_PUBLIC_API_URL || "http://localhost:8000").replace(/\/+$/, "");

/** 서버가 꺼졌거나 오류를 돌려줄 때 던집니다. 화면은 이걸 받아 "다시 시도" 상태를 그립니다.
 *  status: HTTP 상태(닿지 못했으면 0), code: 서버가 준 오류 종류(예: "free_limit", docs/api.md) */
export class ApiError extends Error {
  constructor(
    message: string,
    readonly status = 0,
    readonly code: string | null = null,
  ) {
    super(message);
  }
}

async function getJson<T>(path: string): Promise<T> {
  let res: Response;
  try {
    res = await fetch(`${API_URL}${path}`);
  } catch {
    throw new ApiError("서버에 연결할 수 없어요.");
  }
  if (!res.ok) throw new ApiError(`서버가 오류를 돌려줬어요. (${res.status})`);
  return (await res.json()) as T;
}

/** 해안·포구 전체. 100곳이 안 되어 한 번에 받아 화면에서 거릅니다. (docs/api.md 의 GET /coast) */
export async function fetchCoastPlaces(): Promise<CoastPlace[]> {
  const data = await getJson<{ items: ApiCoastPlace[]; total: number }>("/coast");
  return data.items.map(fromApiCoast);
}

/** 코스의 실제 도로 거리·시간과 지도에 그릴 도로 선 (docs/api.md 의 GET /coast/route) */
export type CoastRoute = {
  source: string;
  mode: TravelMode;
  legs: RoadLeg[];
  path: [number, number][]; // [위도, 경도]
  total_km: number;
  total_minutes: number;
};

/** 들르는 순서대로 장소 번호 2~10개와 이동수단. 서버가 못 구하면(503) ApiError 를 던지고, 화면은 직선 어림값을 씁니다. */
export async function fetchCoastRoute(ids: number[], mode: TravelMode = "car"): Promise<CoastRoute> {
  return getJson<CoastRoute>(`/coast/route?ids=${ids.join(",")}&mode=${mode}`);
}

/** 오늘(한국 날짜) 제주 일출·일몰 — 한국천문연구원 공식 값 (docs/api.md 의 GET /coast/sun). 키가 없으면 503 → ApiError */
export async function fetchSunTimes(): Promise<SunTimes> {
  return getJson<SunTimes>("/coast/sun");
}

/** 지금 바다 상태 — 권역별 파도 · 수온 · 물때 (docs/api.md 의 GET /coast/sea) */
export async function fetchSeaState(): Promise<SeaState> {
  return getJson<SeaState>("/coast/sea");
}

/** 오늘의 바당 추천 — 지금 시각 · 계절 · 날씨로 서버가 고른 주제와 장소 (docs/api.md 의 GET /coast/today) */
export async function fetchTodayPick(): Promise<TodayPick> {
  return fromApiToday(await getJson<ApiTodayPick>("/coast/today"));
}

/** 장소 한 곳의 여행 정보 — 한국관광공사 공식 값 (docs/api.md 의 GET /coast/{id}/info). 못 받으면 ApiError */
export async function fetchTravelInfo(placeId: number): Promise<TravelInfo> {
  return getJson<TravelInfo>(`/coast/${placeId}/info`);
}

// ---------- 바당 도우미 (로그인 필요, docs/api.md 의 POST /coast/chat) ----------
// token: 로그인 토큰(Authorization: Bearer). aiKey: 이 브라우저에 보관한 내 Gemini 키(X-Gemini-Key) — 서버는 이 요청에만 씁니다.
type Auth = { token: string; aiKey?: string | null };

async function sendWithAuth<T>(path: string, auth: Auth, init: { method?: string; body?: unknown } = {}): Promise<T> {
  const headers: Record<string, string> = { Authorization: `Bearer ${auth.token}` };
  if (auth.aiKey) headers["X-Gemini-Key"] = auth.aiKey;
  if (init.body !== undefined) headers["Content-Type"] = "application/json";
  let res: Response;
  try {
    res = await fetch(`${API_URL}${path}`, {
      method: init.method ?? "GET",
      headers,
      body: init.body === undefined ? undefined : JSON.stringify(init.body),
    });
  } catch {
    throw new ApiError("서버에 연결할 수 없어요.");
  }
  if (!res.ok) {
    // 서버 오류 본문: {"detail": {"code", "message"}} 또는 {"detail": "글"}
    const body = await res.json().catch(() => null);
    const detail = body?.detail;
    const code = typeof detail === "object" && detail ? (detail.code ?? null) : null;
    const message = typeof detail === "object" && detail ? detail.message : typeof detail === "string" ? detail : null;
    throw new ApiError(message || `서버가 오류를 돌려줬어요. (${res.status})`, res.status, res.status === 401 ? "login" : code);
  }
  if (res.status === 204) return undefined as T; // 지우기처럼 본문 없는 대답
  return (await res.json()) as T;
}

/** 바당 도우미에게 묻기. 무료를 다 썼으면 code "free_limit", 너무 빠르면 "rate_limit", 키가 틀리면 "bad_key" 인 ApiError */
export async function sendChat(message: string, history: ChatTurn[], auth: Auth): Promise<ChatReply> {
  return sendWithAuth<ChatReply>("/coast/chat", auth, { method: "POST", body: { message, history } });
}

/** 무료 남은 횟수 · 오늘 쓴 횟수 (GET /coast/chat/quota) */
export async function fetchChatQuota(token: string): Promise<ChatQuota> {
  return sendWithAuth<ChatQuota>("/coast/chat/quota", { token });
}

/** 내 키를 쓸 수 있는지 (POST /coast/chat/key-check). 키는 저장되지 않습니다. */
export async function checkAiKey(token: string, aiKey: string): Promise<KeyCheck> {
  return sendWithAuth<KeyCheck>("/coast/chat/key-check", { token, aiKey }, { method: "POST" });
}

// ---------- 나만의 바당길 (로그인 필요, docs/api.md 의 /me/courses) ----------

/** 내가 저장한 바당길 한 묶음. 새로 저장한 것이 먼저. cursor 는 앞 묶음의 next_cursor (커서 페이징) */
export async function fetchMyCourses(token: string, cursor: number | null = null): Promise<Page<MyCourse>> {
  return sendWithAuth<Page<MyCourse>>(`/me/courses${pageQuery({ cursor, size: 20 })}`, { token });
}

/** 저장. 없는 장소면 404, 너무 많이 저장했으면 code "too_many" 인 ApiError */
export async function saveMyCourse(token: string, title: string, placeIds: number[]): Promise<MyCourse> {
  return sendWithAuth<MyCourse>("/me/courses", { token }, { method: "POST", body: { title, place_ids: placeIds } });
}

export async function deleteMyCourse(token: string, id: number): Promise<void> {
  await sendWithAuth<void>(`/me/courses/${id}`, { token }, { method: "DELETE" });
}

// ---------- 찜한 곳 (로그인 필요, docs/api.md 의 /me/saved-places) ----------

/** 내가 찜한 장소 번호 전부. 최근에 찜한 것이 먼저.
 *  하트를 그리려면 전부가 필요해서 next_cursor 가 null 이 될 때까지 50개씩 이어 받습니다. (찜은 200곳까지) */
export async function fetchSavedPlaces(token: string): Promise<number[]> {
  const items = await collectPages((cursor) =>
    sendWithAuth<Page<{ place_id: number }>>(`/me/saved-places${pageQuery({ cursor, size: 50 })}`, { token }),
  );
  return items.map((i) => i.place_id);
}

/** 찜하기 (이미 찜했으면 그대로). 너무 많으면 code "too_many" 인 ApiError */
export async function savePlace(token: string, placeId: number): Promise<void> {
  await sendWithAuth<unknown>(`/me/saved-places/${placeId}`, { token }, { method: "PUT" });
}

export async function unsavePlace(token: string, placeId: number): Promise<void> {
  await sendWithAuth<void>(`/me/saved-places/${placeId}`, { token }, { method: "DELETE" });
}

/** 내가 동의한 개인정보 수집·이용 동의서 버전 (docs/api.md 의 GET /me/consent) */
export async function fetchConsent(token: string): Promise<ServerConsent> {
  return sendWithAuth<ServerConsent>("/me/consent", { token });
}

/** 동의 기록 남기기 (PUT /me/consent). 옛 버전이면 400 old_version */
export async function putConsent(token: string, version: string): Promise<ServerConsent> {
  return sendWithAuth<ServerConsent>("/me/consent", { token }, { method: "PUT", body: { version } });
}

/** 계정 삭제 · 탈퇴 (DELETE /me). 내 기록과 로그인 계정을 모두 지웁니다. 실패하면 code "delete_failed" 인 ApiError */
export async function deleteAccount(token: string): Promise<void> {
  await sendWithAuth<void>("/me", { token }, { method: "DELETE" });
}

// ---------- 관리자: 해안·포구 관리 (docs/api.md 의 /admin, ADMIN_EMAILS 로 로그인한 사람만) ----------

/** 관리자인가. 서버가 204 면 true, 403(관리자 아님) 이면 false. 그 밖의 오류는 ApiError */
export async function checkAdmin(token: string): Promise<boolean> {
  try {
    await sendWithAuth<void>("/admin/check", { token });
    return true;
  } catch (e) {
    if (e instanceof ApiError && e.status === 403) return false;
    throw e;
  }
}

/** 장소 목록 · 검색 한 묶음 (숨긴 곳 포함, 커서 페이징) */
export async function fetchAdminPlaces(token: string, filter: AdminFilter, cursor: number | null = null): Promise<Page<AdminPlace>> {
  const query = pageQuery({ q: filter.q.trim(), area: filter.area, kind: filter.kind, hidden: filter.hidden, cursor, size: 20 });
  return sendWithAuth<Page<AdminPlace>>(`/admin/places${query}`, { token });
}

export async function createAdminPlace(token: string, body: PlaceBody): Promise<AdminPlace> {
  return sendWithAuth<AdminPlace>("/admin/places", { token }, { method: "POST", body });
}

/** 보낸 칸만 고칩니다. { hidden: false } 면 되살리기 */
export async function updateAdminPlace(token: string, id: number, changes: Partial<PlaceBody> & { hidden?: boolean }): Promise<AdminPlace> {
  return sendWithAuth<AdminPlace>(`/admin/places/${id}`, { token }, { method: "PATCH", body: changes });
}

/** 지우기 = 숨기기 (서버가 진짜로 지우지 않음) */
export async function hideAdminPlace(token: string, id: number): Promise<void> {
  await sendWithAuth<void>(`/admin/places/${id}`, { token }, { method: "DELETE" });
}
