// 모든 화면에 붙이는 보안 헤더 (docs/security-check.md "고칠 것" 1번).
// next.config.ts 가 빌드할 때 부릅니다. 화면 없이 테스트하려고 순수 함수로 뺐습니다.
//
// - frame-ancestors 'none' · X-Frame-Options: 다른 사이트가 우리 화면을 몰래 겹쳐 누르게 하는 것(클릭재킹)을 막음
// - CSP: 정한 곳에서만 스크립트 · 글꼴 · 연결을 받음. Next.js 가 넣는 인라인 스크립트 때문에 'unsafe-inline' 은 남김
//   (교재용으로 nonce 까지는 쓰지 않음)
// - 사진은 공공데이터 · 위키미디어 · 지도 타일 등 여러 곳이라 https 는 모두 허용

type CspInput = {
  apiUrl?: string;
  supabaseUrl?: string;
  dev?: boolean;
};

// 주소에서 "https://host:port" 부분만. 비었거나 이상하면 빈 글자.
export function originOf(url: string | undefined): string {
  if (!url) return "";
  try {
    return new URL(url).origin;
  } catch {
    return "";
  }
}

export function buildCsp({ apiUrl, supabaseUrl, dev = false }: CspInput): string {
  const api = originOf(apiUrl);
  const supabase = originOf(supabaseUrl);
  const connect = ["'self'", api, supabase, supabase && supabase.replace(/^https:/, "wss:")];
  if (dev) connect.push("ws:", "http://localhost:*"); // 개발 서버의 바로 고침(HMR)과 로컬 api
  const rules = [
    "default-src 'self'",
    // 개발 서버는 eval 을 씀 (빌드한 운영 화면에는 넣지 않음)
    `script-src 'self' 'unsafe-inline'${dev ? " 'unsafe-eval'" : ""}`,
    "style-src 'self' 'unsafe-inline' https://cdn.jsdelivr.net",
    "font-src 'self' data: https://cdn.jsdelivr.net",
    "img-src 'self' data: blob: https:",
    `connect-src ${connect.filter(Boolean).join(" ")}`,
    "frame-ancestors 'none'",
    "base-uri 'self'",
    "form-action 'self'",
    "object-src 'none'",
  ];
  return rules.join("; ");
}

export function securityHeaders(input: CspInput): { key: string; value: string }[] {
  return [
    { key: "Content-Security-Policy", value: buildCsp(input) },
    { key: "X-Frame-Options", value: "DENY" },
    { key: "X-Content-Type-Options", value: "nosniff" },
    { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
    { key: "Permissions-Policy", value: "camera=(), microphone=(), geolocation=()" },
  ];
}
