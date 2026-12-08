// 화면 파일(page.tsx)이 "use client" 라서 제목(metadata)은 여기서 정합니다.
import type { Metadata } from "next";
import { MY_COURSE_TEXT } from "@/lib/brand";

export const metadata: Metadata = { title: MY_COURSE_TEXT.title, description: MY_COURSE_TEXT.subtitle };

export default function MyCourseLayout({ children }: { children: React.ReactNode }) {
  return children;
}
