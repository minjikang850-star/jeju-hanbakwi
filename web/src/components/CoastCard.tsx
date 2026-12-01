// 해안 카드. 비짓제주 카드처럼 위에 그림, 왼쪽 위에 배지, 아래에 이름과 한 줄 소개를 둡니다.
// 사진이 있으면 사진을, 없으면 종류별 색과 아이콘(대체 그림)을 보여 줍니다.
import Image from "next/image";
import { Anchor, MapPin, Mountain, Utensils, Waves } from "lucide-react";
import type { CoastKind, CoastPlace } from "@/lib/coast";

// 색은 globals.css 토큰(primary·secondary·ink)만 씁니다.
const LOOK: Record<CoastKind, { Icon: typeof Waves; bg: string }> = {
  해변: { Icon: Waves, bg: "bg-linear-to-br from-secondary to-secondary/50" },
  "해안 명소": { Icon: Mountain, bg: "bg-linear-to-br from-primary to-primary/50" },
  포구: { Icon: Anchor, bg: "bg-linear-to-br from-ink to-secondary/80" },
  맛집: { Icon: Utensils, bg: "bg-linear-to-br from-primary-dark to-ink/70" },
};

export function CoastCard({ place, wide = false }: { place: CoastPlace; wide?: boolean }) {
  const { Icon, bg } = LOOK[place.kind];
  const image = place.image;

  return (
    <article className="flex h-full flex-col overflow-hidden rounded-card border border-line bg-surface">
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
        <span className="absolute left-3 top-3 rounded-pill bg-surface px-2.5 py-1 text-xs font-bold text-ink">
          {place.kind}
        </span>
      </div>
      {image && (
        <p className="px-4 pt-2 text-[11px] text-muted">
          <a href={image.page} target="_blank" rel="noopener noreferrer" className="hover:underline">
            사진: {image.author} · {image.license}
          </a>
        </p>
      )}
      <div className="flex flex-1 flex-col gap-1.5 p-4">
        <h3 className="font-bold">{place.title}</h3>
        <p className="line-clamp-2 text-sm text-muted">{place.one_liner}</p>
        <p className="mt-auto flex items-center gap-1 pt-1 text-xs text-muted">
          <MapPin size={13} aria-hidden="true" />
          {place.area} · {place.address}
        </p>
        <p className="flex flex-wrap gap-1.5 text-xs font-medium text-secondary">
          {place.tags.map((t) => (
            <span key={t}>#{t}</span>
          ))}
        </p>
      </div>
    </article>
  );
}
