// 메인(/) = 해안·포구 화면. 화면은 components/CoastMain.tsx 에서 조립합니다.
// 이 파일은 서버 컴포넌트라서 제목(metadata)을 여기서 정합니다.
import type { Metadata } from "next";
import { CoastMain } from "@/components/CoastMain";
import { BRAND } from "@/lib/brand";

export const metadata: Metadata = { title: { absolute: `${BRAND.name} - ${BRAND.tagline}` }, description: BRAND.description };

export default function HomePage() {
  return <CoastMain />;
}
