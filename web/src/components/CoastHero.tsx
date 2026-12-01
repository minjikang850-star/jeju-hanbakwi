// 메인 맨 위의 큰 사진 배너 + 검색칸.
// 여행 예약 사이트 첫 화면처럼 "사진 한 장 + 큰 제목 + 흰 검색칸" 을 둡니다.
// 사진은 데이터에서 사진이 있는 첫 곳을 쓰고, 없거나 못 불러오면 바다색 배경이 보입니다.
import Image from "next/image";
import { Search } from "lucide-react";
import type { CoastPlace } from "@/lib/coast";
import { COAST_TEXT } from "@/lib/brand";

type Props = {
  hero: CoastPlace | null;
  draft: string;
  onDraft: (text: string) => void;
  onSearch: () => void;
};

export function CoastHero({ hero, draft, onDraft, onSearch }: Props) {
  const image = hero?.image;

  return (
    <section className="relative -mx-4 -mt-6 flex min-h-[380px] flex-col justify-end overflow-hidden bg-linear-to-br from-secondary to-ink px-5 pb-8 pt-16 text-white md:mx-0 md:mt-0 md:min-h-[440px] md:rounded-card md:px-12 md:pb-12">
      {image && (
        <Image src={image.src} alt="" fill priority sizes="(min-width: 1152px) 1152px, 100vw" className="object-cover" />
      )}
      {/* 사진 위 글자가 잘 읽히도록 아래쪽을 어둡게 덮습니다. */}
      <div className="absolute inset-0 bg-linear-to-t from-ink/85 via-ink/35 to-ink/10" aria-hidden="true" />

      <div className="relative max-w-2xl space-y-3">
        <p className="text-sm font-semibold text-white/85">{COAST_TEXT.eyebrow}</p>
        <h1 className="text-3xl font-extrabold leading-tight md:text-5xl">{COAST_TEXT.title}</h1>
        <p className="text-xs text-white/70 md:text-sm">{COAST_TEXT.titleMeaning}</p>
        <p className="text-white/85 md:text-lg">{COAST_TEXT.subtitle}</p>

        <form
          role="search"
          aria-label={COAST_TEXT.searchLabel}
          onSubmit={(e) => {
            e.preventDefault();
            onSearch();
          }}
          className="mt-5 flex items-center gap-2 rounded-pill bg-surface p-1.5 pl-4 text-ink shadow-lg"
        >
          <Search size={20} className="shrink-0 text-muted" aria-hidden="true" />
          <input
            type="search"
            value={draft}
            onChange={(e) => onDraft(e.target.value)}
            placeholder={COAST_TEXT.searchPlaceholder}
            aria-label={COAST_TEXT.searchLabel}
            className="min-w-0 flex-1 bg-transparent py-2 text-sm outline-none placeholder:text-muted md:text-base"
          />
          <button type="submit" className="shrink-0 rounded-pill bg-primary px-4 py-2.5 text-sm font-bold text-white hover:bg-primary-dark md:px-6">
            {COAST_TEXT.searchButton}
          </button>
        </form>
      </div>

      {image && hero && (
        <a
          href={image.page}
          target="_blank"
          rel="noopener noreferrer"
          className="absolute bottom-2 right-3 text-[11px] text-white/70 hover:underline"
        >
          사진: {hero.title} · {image.author} · {image.license}
        </a>
      )}
    </section>
  );
}
