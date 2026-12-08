// 화면 파일(page.tsx)이 "use client" 라서 제목(metadata)은 여기서 정합니다.
import type { Metadata } from "next";

export const metadata: Metadata = { title: "장소 정보" };

export default function PlaceLayout({ children }: { children: React.ReactNode }) {
  return children;
}
