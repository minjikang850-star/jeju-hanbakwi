// 해녀 테마를 골랐을 때 결과 위에 붙는 짧은 안내 (트윈쉽스 참고자료 3.6 "이야기 한 꼭지 · 제주 해녀").
// 해녀 문화 한 줄 + 지켜 줄 것 + 출처. 해녀와 이어지는 곳은 아래 결과 카드(#해녀)로 보여 줍니다.
import { ExternalLink, Eye } from "lucide-react";
import { STORY_TEXT } from "@/lib/brand";

export function HaenyeoNote() {
  return (
    <aside aria-label={STORY_TEXT.title} className="space-y-2 rounded-card border border-line bg-surface p-4 text-sm">
      <p className="font-bold">{STORY_TEXT.title}</p>
      <p className="text-ink">{STORY_TEXT.body[0]}</p>
      <ul className="space-y-1">
        {STORY_TEXT.rules.map((rule) => (
          <li key={rule} className="flex gap-1.5 text-xs font-medium text-secondary">
            <Eye size={14} className="mt-px shrink-0" aria-hidden="true" />
            {rule}
          </li>
        ))}
      </ul>
      <p className="flex flex-wrap gap-x-3 gap-y-1 text-xs text-muted">
        {STORY_TEXT.sourceLabel}
        {STORY_TEXT.sources.map((s) => (
          <a key={s.url} href={s.url} target="_blank" rel="noopener noreferrer" className="inline-flex items-center gap-0.5 font-semibold text-secondary hover:underline">
            {s.label}
            <ExternalLink size={11} aria-hidden="true" />
          </a>
        ))}
      </p>
    </aside>
  );
}
