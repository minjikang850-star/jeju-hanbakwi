// 해안 카드. 여행 상품 카드처럼 위에 사진, 아래에 "종류 · 권역" 작은 줄 → 이름 → 해시태그 칩 → 한 줄 소개 순서입니다.
// 사진이 있으면 사진을, 없으면 종류별 색과 아이콘(대체 그림)을 보여 줍니다.
// 카드 어디를 눌러도 상세(/coast/[id])로 갑니다: 이름 링크를 카드 전체로 늘리고(after:inset-0),
// 카드 안의 다른 링크(사진 출처·공식 안내)는 그 위(z-10)에 올려 따로 눌리게 합니다. (링크 안에 링크를 넣을 수 없어서)
import Image from "next/image";
import Link from "next/link";
import { Anchor, MapPin, Mountain, Sunrise, Sunset, Utensils, Waves } from "lucide-react";
import { sectionOf, type CoastKind, type CoastPlace } from "@/lib/coast";
import { sunSpots } from "@/lib/place";
import { PLACE_TEXT } from "@/lib/brand";
import { PlaceGuideNotes } from "./PlaceGuideNotes";

// 색은 globals.css 토큰(primary·secondary·ink)만 씁니다.
const LOOK: Record<CoastKind, { Icon: typeof Waves; bg: string }> = {
  해변: { Icon: Waves, bg: "bg-linear-to-br from-primary to-seaglass" },
  "해안 명소": { Icon: Mountain, bg: "bg-linear-to-br from-jejustone to-ink/70" },
  포구: { Icon: Anchor, bg: "bg-linear-to-br from-ink to-primary" },
  맛집: { Icon: Utensils, bg: "bg-linear-to-br from-secondary to-jejustone/70" },
};

export function CoastCard({ place, wide = false }: { place: CoastPlace; wide?: boolean }) {
  const { Icon, bg } = LOOK[place.kind];
  const image = place.image;

  return (
    <article className="relative flex h-full flex-col overflow-hidden rounded-card border border-line bg-surface transition-shadow hover:shadow-lg">
      {/* 사진 아래에도 대체 그림 색을 깔아 두어, 사진을 못 불러와도 빈 칸이 되지 않게 합니다. */}
      <div className={`relative flex items-center justify-center ${bg} ${wide ? "aspect-video" : "aspect-[4/3]"}`}>
        {image ? (
          <Image
            src={image.src}
            alt={place.title}
            fill
            sizes="(min-width: 1024px) 33vw, (min-width: 640px) 50vw, 100vw"
            className="object-cover"
          />
        ) : (
          <Icon size={44} className="text-white/80" aria-hidden="true" />
        )}
        {/* 메인 섹션과 같은 이름(물놀이 · 배 타기 · 해안 절경 · 포구·이야기 · 맛집)이라 어느 줄의 카드인지 바로 보입니다. */}
        <span className="absolute left-3 top-3 rounded-md bg-primary px-2 py-0.5 text-xs font-bold text-white">{sectionOf(place)}</span>
        {/* 일출·일몰 명소 표시 (해시태그 #일출 · #노을) */}
        <span className="absolute right-3 top-3 flex flex-col items-end gap-1">
          {sunSpots(place).map((s) => (
            <span key={s} className="inline-flex items-center gap-1 rounded-md bg-surface/95 px-2 py-0.5 text-xs font-bold text-secondary shadow-sm">
              {s === "일출" ? <Sunrise size={13} aria-hidden="true" /> : <Sunset size={13} aria-hidden="true" />}
              {PLACE_TEXT.sunHeading[s]}
            </span>
          ))}
        </span>
        {/* 사진 출처는 사진 위 오른쪽 아래에 작게 */}
        {image && (
          <a
            href={image.page}
            target="_blank"
            rel="noopener noreferrer"
            className="absolute bottom-1.5 right-2 z-10 rounded bg-ink/50 px-1.5 text-[10px] text-white/90 hover:underline"
          >
            사진: {image.author} · {image.license}
          </a>
        )}
      </div>
      <div className="flex flex-1 flex-col gap-2 p-4">
        <p className="text-xs text-muted">
          {sectionOf(place)} · {place.area}
        </p>
        <h3 className="line-clamp-2 font-bold leading-snug">
          <Link href={`/coast/${place.id}`} className="after:absolute after:inset-0 after:content-[''] hover:text-secondary">
            {place.title}
          </Link>
        </h3>
        <p className="flex flex-wrap gap-1.5">
          {place.tags.map((t) => (
            <span key={t} className="rounded-md border border-line bg-sand px-1.5 py-0.5 text-xs text-muted">
              #{t}
            </span>
          ))}
        </p>
        <p className="line-clamp-2 text-sm text-muted">{place.one_liner}</p>
        <div className="relative z-10">
          <PlaceGuideNotes place={place} />
        </div>
        <p className="mt-auto flex items-center gap-1 pt-1 text-xs text-muted">
          <MapPin size={13} aria-hidden="true" />
          {place.address}
        </p>
      </div>
    </article>
  );
}
