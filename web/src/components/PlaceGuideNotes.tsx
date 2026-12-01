// 장소 카드·코스 일정 아래에 붙는 "공식 안내 링크" 와 "보기만 해 주세요" 주의.
// 어떤 장소에 무엇을 붙일지는 lib/official.ts 의 guideFor 가 정합니다. 붙일 것이 없으면 아무것도 그리지 않습니다.
import { Eye, ExternalLink, Info } from "lucide-react";
import { guideFor } from "@/lib/official";
import type { CoastPlace } from "@/lib/coast";
import { GUIDE_TEXT } from "@/lib/brand";

export function PlaceGuideNotes({ place }: { place: CoastPlace }) {
  const guide = guideFor(place);
  if (!guide) return null;

  return (
    <div className="space-y-2">
      {guide.cautions.map((c) => (
        <p key={c} className="flex gap-1.5 rounded-md bg-primary/10 px-2.5 py-2 text-xs font-medium text-primary-dark">
          <Eye size={14} className="mt-px shrink-0" aria-hidden="true" />
          {GUIDE_TEXT.cautions[c]}
        </p>
      ))}
      {guide.needs.length > 0 && (
        <div className="rounded-md border border-line bg-sand px-2.5 py-2 text-xs">
          <p className="flex gap-1.5 text-ink">
            <Info size={14} className="mt-px shrink-0 text-secondary" aria-hidden="true" />
            <span>
              <strong>{GUIDE_TEXT.needsPrefix}</strong> {guide.needs.join(" · ")}
            </span>
          </p>
          <ul className="mt-1.5 flex flex-wrap gap-x-3 gap-y-1 pl-5">
            {guide.links.map((link) => (
              <li key={link.url}>
                <a
                  href={link.url}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="inline-flex items-center gap-0.5 font-semibold text-secondary hover:underline"
                >
                  {link.label}
                  <ExternalLink size={11} aria-hidden="true" />
                </a>
              </li>
            ))}
          </ul>
        </div>
      )}
    </div>
  );
}
