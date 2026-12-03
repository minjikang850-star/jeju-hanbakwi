// 서버(api/) 를 부르는 곳은 이 파일 하나입니다. 화면·훅은 여기 함수만 씁니다.
// 서버 주소는 .env.local(배포에서는 Vercel 환경변수) 의 NEXT_PUBLIC_API_URL 로 정합니다.
import { fromApiCoast, type ApiCoastPlace, type CoastPlace } from "./coast";
import type { RoadLeg } from "./course";
import type { ChatReply, ChatTurn } from "./chat";
import type { SunTimes, TravelInfo } from "./place";

const API_URL = (process.env.NEXT_PUBLIC_API_URL || "http://localhost:8000").replace(/\/+$/, "");

/** 서버가 꺼졌거나 오류를 돌려줄 때 던집니다. 화면은 이걸 받아 "다시 시도" 상태를 그립니다. */
export class ApiError extends Error {}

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

/** 해안·포구 전체. 47곳 정도라 한 번에 받아 화면에서 거릅니다. (docs/api.md 의 GET /coast) */
export async function fetchCoastPlaces(): Promise<CoastPlace[]> {
  const data = await getJson<{ items: ApiCoastPlace[]; total: number }>("/coast");
  return data.items.map(fromApiCoast);
}

/** 코스의 실제 도로 거리·시간과 지도에 그릴 도로 선 (docs/api.md 의 GET /coast/route) */
export type CoastRoute = {
  source: string;
  legs: RoadLeg[];
  path: [number, number][]; // [위도, 경도]
  total_km: number;
  total_minutes: number;
};

/** 들르는 순서대로 장소 번호 2~10개. 서버가 못 구하면(503) ApiError 를 던지고, 화면은 직선 어림값을 씁니다. */
export async function fetchCoastRoute(ids: number[]): Promise<CoastRoute> {
  return getJson<CoastRoute>(`/coast/route?ids=${ids.join(",")}`);
}

/** 오늘(한국 날짜) 제주 일출·일몰 — 한국천문연구원 공식 값 (docs/api.md 의 GET /coast/sun). 키가 없으면 503 → ApiError */
export async function fetchSunTimes(): Promise<SunTimes> {
  return getJson<SunTimes>("/coast/sun");
}

/** 장소 한 곳의 여행 정보 — 한국관광공사 공식 값 (docs/api.md 의 GET /coast/{id}/info). 못 받으면 ApiError */
export async function fetchTravelInfo(placeId: number): Promise<TravelInfo> {
  return getJson<TravelInfo>(`/coast/${placeId}/info`);
}

/** 바당 도우미에게 묻기 (docs/api.md 의 POST /coast/chat). 키가 없거나 AI 가 못 답하면 503 → ApiError */
export async function sendChat(message: string, history: ChatTurn[]): Promise<ChatReply> {
  let res: Response;
  try {
    res = await fetch(`${API_URL}/coast/chat`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ message, history }),
    });
  } catch {
    throw new ApiError("서버에 연결할 수 없어요.");
  }
  if (!res.ok) throw new ApiError(`서버가 오류를 돌려줬어요. (${res.status})`);
  return (await res.json()) as ChatReply;
}
