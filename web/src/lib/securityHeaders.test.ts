import { describe, expect, it } from "vitest";
import { buildCsp, originOf, securityHeaders } from "./securityHeaders";

const API = "https://jeju-hanbakwi-api-nine.vercel.app";
const SUPA = "https://abcd.supabase.co";

describe("보안 헤더 (docs/security-check.md)", () => {
  it("주소에서 origin 만 뽑고, 비었거나 이상하면 빈 글자", () => {
    expect(originOf(API + "/coast")).toBe(API);
    expect(originOf(undefined)).toBe("");
    expect(originOf("이상한 값")).toBe("");
  });

  it("운영 CSP: 우리 서버 · Supabase 에만 연결하고, 다른 사이트에 겹쳐 보이지 않게", () => {
    const csp = buildCsp({ apiUrl: API, supabaseUrl: SUPA });
    expect(csp).toContain(`connect-src 'self' ${API} ${SUPA} wss://abcd.supabase.co`);
    expect(csp).toContain("frame-ancestors 'none'");
    expect(csp).toContain("object-src 'none'");
    expect(csp).not.toContain("unsafe-eval");
    expect(csp).not.toContain("localhost");
  });

  it("개발 CSP 에만 eval · 로컬 연결을 허용", () => {
    const csp = buildCsp({ apiUrl: "http://localhost:8000", supabaseUrl: "", dev: true });
    expect(csp).toContain("'unsafe-eval'");
    expect(csp).toContain("http://localhost:*");
  });

  it("클릭재킹 · 형식 추측 막기 헤더를 함께 준다", () => {
    const keys = securityHeaders({ apiUrl: API }).map((h) => h.key);
    expect(keys).toEqual(expect.arrayContaining(["Content-Security-Policy", "X-Frame-Options", "X-Content-Type-Options", "Referrer-Policy"]));
  });
});
