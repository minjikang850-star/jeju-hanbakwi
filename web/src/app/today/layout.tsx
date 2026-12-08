// 화면 파일(page.tsx)이 "use client" 라서 제목(metadata)은 여기서 정합니다.
import type { Metadata } from "next";
import { TODAY_TEXT } from "@/lib/brand";

export const metadata: Metadata = { title: TODAY_TEXT.eyebrow };

export default function TodayLayout({ children }: { children: React.ReactNode }) {
  return children;
}
