// 서버(api/) 를 부르는 곳은 이 파일 하나입니다. 화면·훅은 여기 함수만 씁니다.
// 서버 주소는 .env.local(배포에서는 Vercel 환경변수) 의 NEXT_PUBLIC_API_URL 로 정합니다.
import { fromApiCoast, type ApiCoastPlace, type CoastPlace } from "./coast";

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
