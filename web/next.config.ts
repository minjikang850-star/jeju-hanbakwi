import type { NextConfig } from "next";

// 교재용으로 설정을 최소로 유지합니다.
const nextConfig: NextConfig = {
  // 해안 카드 사진(위키미디어 공용의 CC0·퍼블릭 도메인 사진)을 next/image 로 불러오기 위해 허용합니다.
  images: {
    remotePatterns: [
      { protocol: "https", hostname: "thumb.wikimedia.org", pathname: "/wikipedia/commons/**" },
      // 메인 배너 사진 (Unsplash 라이선스, lib/brand.ts 의 HERO_IMAGE)
      { protocol: "https", hostname: "images.unsplash.com", pathname: "/photo-*" },
    ],
  },
  // 메인(/)이 해안·포구 화면이 되었으므로, 예전 주소(/coast)로 들어와도 메인으로 보냅니다.
  // 코스 짜기(/coast/course)는 주소 그대로입니다.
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
