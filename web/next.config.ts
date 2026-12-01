import type { NextConfig } from "next";

// 교재용으로 설정을 최소로 유지합니다.
const nextConfig: NextConfig = {
  // 해안 카드 사진(위키미디어 공용의 CC0·퍼블릭 도메인 사진)을 next/image 로 불러오기 위해 허용합니다.
  images: {
    remotePatterns: [{ protocol: "https", hostname: "thumb.wikimedia.org", pathname: "/wikipedia/commons/**" }],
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
