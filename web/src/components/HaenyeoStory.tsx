// 메인의 "이야기 한 꼭지 · 제주 해녀" 섹션 (트윈쉽스 참고자료 3.6).
// 해녀 문화 한 단락 + 지켜 줄 것 + 해녀와 이어지는 우리 장소(누르면 상세) + 출처.
import Link from "next/link";
import { ChevronRight, ExternalLink, Eye } from "lucide-react";
import type { CoastPlace } from "@/lib/coast";
import { HAENYEO_PLACES } from "@/lib/story";
import { STORY_TEXT } from "@/lib/brand";

export function HaenyeoStory({ places }: { places: CoastPlace[] }) {
  const byTitle = new Map(places.map((p) => [p.title, p]));
  const linked = HAENYEO_PLACES.flatMap((s) => {
    const place = byTitle.get(s.title);
    return place ? [{ place, line: s.line }] : [];
  });

  return (
    <section aria-labelledby="story-heading" className="space-y-4 rounded-card bg-seaglass/20 p-5 md:p-7">
      <div className="space-y-2">
        <p className="text-sm font-semibold text-secondary">{STORY_TEXT.eyebrow}</p>
        <h2 id="story-heading" className="text-xl font-extrabold md:text-2xl">
          {STORY_TEXT.title}
        </h2>
        {STORY_TEXT.body.map((line) => (
          <p key={line} className="text-sm leading-relaxed text-ink md:text-base">
            {line}
          </p>
        ))}
      </div>

      <ul className="space-y-1.5">
        {STORY_TEXT.rules.map((rule) => (
          <li key={rule} className="flex gap-1.5 rounded-md bg-jejustone/15 px-2.5 py-2 text-xs font-medium text-secondary">
            <Eye size={14} className="mt-px shrink-0" aria-hidden="true" />
            {rule}
          </li>
        ))}
      </ul>

      {linked.length > 0 && (
        <div className="space-y-2">
          <p className="text-sm font-bold">{STORY_TEXT.placesHeading}</p>
          <ul className="grid gap-2 md:grid-cols-2">
            {linked.map(({ place, line }) => (
              <li key={place.id}>
                <Link href={`/coast/${place.id}`} className="flex h-full items-start gap-2 rounded-card border border-line bg-surface p-3 hover:border-primary">
                  <span className="min-w-0 flex-1">
                    <span className="block font-bold">{place.title}</span>
                    <span className="text-xs text-muted">{line}</span>
                  </span>
                  <ChevronRight size={16} className="mt-1 shrink-0 text-muted" aria-hidden="true" />
                </Link>
              </li>
            ))}
          </ul>
        </div>
      )}

      <p className="flex flex-wrap gap-x-3 gap-y-1 text-xs text-muted">
        {STORY_TEXT.sourceLabel}
        {STORY_TEXT.sources.map((s) => (
          <a key={s.url} href={s.url} target="_blank" rel="noopener noreferrer" className="inline-flex items-center gap-0.5 font-semibold text-secondary hover:underline">
            {s.label}
            <ExternalLink size={11} aria-hidden="true" />
          </a>
        ))}
      </p>
    </section>
  );
}
