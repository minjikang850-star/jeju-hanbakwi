// 바당올레 로고: 제주 섬 모양(실제 해안선의 주요 지점을 이은 곡선) 가운데에 흰 한라산, 그 아래로 바다빛 바닷길.
// 앱(widgets/brand_logo.dart)도 같은 좌표로 그립니다. 색은 globals.css 토큰.
import { BRAND } from "@/lib/brand";

const ISLAND =
  "M2.4 40.3C2.8 36.7 8.8 31 12 27.4C15.2 23.8 17.4 21.3 21.6 18.7C25.8 16.1 33.2 13.2 37.2 11.5C41.2 9.8 41.6 9.8 45.6 8.6C49.6 7.4 56.6 5.2 61.2 4.3C65.8 3.4 69 2.2 73.2 2.9C77.4 3.6 83 6.7 86.4 8.6C89.8 10.5 91.8 12.9 93.6 14.4C95.4 15.9 97 16.3 97.2 17.3C97.4 18.3 95.8 19.5 94.8 20.2C93.8 20.9 93 19 91.2 21.6C89.4 24.2 87.6 32.4 84 36C80.4 39.6 75.2 41 69.6 43.2C64 45.4 56.4 48 50.4 49C44.4 50 38.8 48 33.6 49C28.4 50 23.2 54.7 19.2 54.7C15.2 54.7 12.4 51.4 9.6 49C6.8 46.6 2 43.9 2.4 40.3Z";

/** 섬 그림만. 장식이라 화면 읽기 프로그램은 건너뜁니다(이름은 옆 글자가 읽힘). */
export function IslandMark({ className = "" }: { className?: string }) {
  return (
    <svg viewBox="-3 -3 106 64" className={className} aria-hidden="true">
      <path d={ISLAND} fill="var(--color-primary)" />
      <path d="M28 36C36 26 44 34 52 30S66 22 72 28" fill="none" stroke="var(--color-seaglass)" strokeWidth="4.5" strokeLinecap="round" />
      <path d="M42.5 30l4.3-7 4.3 7z" fill="#fff" />
    </svg>
  );
}

/** 상단 로고: 섬 + "바당올레" + 한 줄 소개 */
export function BrandLogo() {
  return (
    <span className="flex items-center gap-2.5">
      <IslandMark className="h-9 w-14 shrink-0" />
      <span className="flex flex-col leading-tight">
        <span className="text-xl font-extrabold tracking-tight text-ink">{BRAND.name}</span>
        <span className="text-[11px] font-medium text-muted">{BRAND.tagline}</span>
      </span>
    </span>
  );
}
