// 화면 파일(page.tsx)이 "use client" 라서 제목(metadata)은 여기서 정합니다.
import type { Metadata } from "next";
import { COAST_TEXT } from "@/lib/brand";

export const metadata: Metadata = { title: COAST_TEXT.title, description: COAST_TEXT.subtitle };

export default function CoastLayout({ children }: { children: React.ReactNode }) {
  return children;
}
