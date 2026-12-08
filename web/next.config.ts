import type { NextConfig } from "next";
import { securityHeaders } from "./src/lib/securityHeaders";

// 교재용으로 설정을 최소로 유지합니다.
const nextConfig: NextConfig = {
  // 해안 카드 사진을 next/image 로 불러오기 위해 허용합니다.
  images: {
    remotePatterns: [
      // 위키미디어 공용의 CC0·퍼블릭 도메인 사진
      { protocol: "https", hostname: "thumb.wikimedia.org", pathname: "/wikipedia/commons/**" },
      // 한국관광공사 TourAPI(공공데이터) 사진, 공공누리 제1·3유형 (출처 표시)
      { protocol: "https", hostname: "tong.visitkorea.or.kr", pathname: "/cms/**" },
      // 제주관광공사 비짓제주 관광정보 오픈 API(공공데이터포털, 이용허락범위 제한 없음)의 사진 — 출처 표시
      { protocol: "https", hostname: "api.cdn.visitjeju.net", pathname: "/photomng/**" },
      // 메인 배너 · 공공데이터 사진이 없는 곳 (Unsplash 라이선스)
      { protocol: "https", hostname: "images.unsplash.com", pathname: "/photo-*" },
    ],
  },
  // 메인(/)이 해안·포구 화면이 되었으므로, 예전 주소(/coast)로 들어와도 메인으로 보냅니다.
  // 코스 짜기(/coast/course)는 주소 그대로입니다.
  // 모든 화면에 보안 헤더(CSP · 클릭재킹 막기 등). 값은 src/lib/securityHeaders.ts 에서 만듭니다.
  async headers() {
    const headers = securityHeaders({
      apiUrl: process.env.NEXT_PUBLIC_API_URL,
      supabaseUrl: process.env.NEXT_PUBLIC_SUPABASE_URL,
      dev: process.env.NODE_ENV !== "production",
    });
    return [{ source: "/:path*", headers }];
  },
  async redirects() {
    return [{ source: "/coast", destination: "/", permanent: false }];
  },
  // Tailwind CSS v4 를 Turbopack 에서 처리하는 설정 (create-next-app 이 만들어 준 그대로)
  turbopack: {
    rules: {
      "*.css": {
        loaders: ["@tailwindcss/turbopack"],
        as: "*.css",
      },
    },
  },
};

export default nextConfig;
