// 장소 상세의 "꼭 알아 둘 것": 해녀 이야기 한 줄(해녀와 이어진 곳) + 참고자료 3.7 의 안전 문구와 공식 링크.
// 무엇을 붙일지는 lib/official.ts 의 safetyFor, 해녀 한 줄은 lib/story.ts 가 정합니다.
import { Anchor, ExternalLink, LifeBuoy, Users } from "lucide-react";
import type { CoastPlace } from "@/lib/coast";
import { safetyFor } from "@/lib/official";
import { storyLineFor } from "@/lib/story";
import { SAFETY_TEXT, STORY_TEXT } from "@/lib/brand";

const ICON = { 결항: Anchor, 물가: LifeBuoy } as const;

export function PlaceSafetyNotes({ place }: { place: CoastPlace }) {
  const story = storyLineFor(place.title);
  const safety = safetyFor(place);
  if (!story && safety.length === 0) return null;

  return (
    <div className="space-y-2">
      {story && (
        <div className="rounded-md border border-seaglass bg-seaglass/15 px-3 py-2.5 text-sm">
          <p className="flex items-center gap-1.5 font-bold">
            <Users size={15} className="text-primary" aria-hidden="true" />
            {STORY_TEXT.placeNoteTitle}
          </p>
          <p className="mt-1 text-ink">{story}</p>
          <p className="mt-1 text-xs text-muted">{STORY_TEXT.rules[0]}</p>
        </div>
      )}
      {safety.map((s) => {
        const Icon = ICON[s];
        const text = SAFETY_TEXT[s];
        return (
          <p key={s} className="flex gap-1.5 rounded-md border border-line bg-sand px-2.5 py-2 text-xs">
            <Icon size={14} className="mt-px shrink-0 text-secondary" aria-hidden="true" />
            <span>
              {text.body}{" "}
              <a href={text.link.url} target="_blank" rel="noopener noreferrer" className="inline-flex items-center gap-0.5 font-semibold text-secondary hover:underline">
                {text.link.label}
                <ExternalLink size={11} aria-hidden="true" />
              </a>
            </span>
          </p>
        );
      })}
    </div>
  );
}
