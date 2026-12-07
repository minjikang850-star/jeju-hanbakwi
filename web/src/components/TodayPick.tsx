"use client";

// 메인 배너 아래 "오늘의 바당 추천". 서버가 지금 시각 · 계절 · 날씨 · 일출·일몰로 고른 주제와 장소를 가로 카드로 보여 줍니다.
// 서버가 꺼져 있으면 이 칸만 짧은 안내와 "다시 시도"로 바뀌고, 메인의 나머지는 그대로입니다.
import { ChevronRight, CloudRain, Moon, Sparkles, Sun, Sunrise, Sunset, Waves, Wind, type LucideIcon } from "lucide-react";
import { CardRow } from "@/components/CardRow";
import { CoastCard } from "@/components/CoastCard";
import { useTodayPick } from "@/hooks/useTodayPick";
import { situationChips, type TodayThemeKey } from "@/lib/today";
import { TODAY_TEXT as T } from "@/lib/brand";

const ICON: Record<TodayThemeKey, LucideIcon> = {
  shelter: CloudRain,
  night: Moon,
  sunrise: Sunrise,
  sunset: Sunset,
  swim: Waves,
  boat: Waves,
  walk: Sun,
  scenic: Wind,
};

export function TodayPick({ onMore }: { onMore: (tag: string) => void }) {
  const { pick, status, retry } = useTodayPick();

  return (
    <section aria-labelledby="today-heading" className="space-y-4">
      <div className="flex items-end justify-between gap-3">
        <div className="space-y-1">
          <p className="flex items-center gap-1 text-xs font-bold text-primary">
            <Sparkles size={14} aria-hidden="true" />
            {T.eyebrow}
          </p>
          <h2 id="today-heading" className="text-xl font-extrabold md:text-2xl">
            {status === "ready" && pick ? pick.theme.title : T.heading}
          </h2>
        </div>
        {status === "ready" && pick && pick.places.length > 0 && (
          <button
            type="button"
            onClick={() => onMore(pick.theme.tag)}
            className="inline-flex shrink-0 items-center gap-0.5 text-sm font-semibold text-primary hover:underline"
          >
            {T.more(pick.theme.tag)}
            <ChevronRight size={16} aria-hidden="true" />
          </button>
        )}
      </div>

      {status === "loading" ? (
        <p role="status" className="rounded-card border border-line bg-surface p-4 text-sm text-muted">
          {T.loading}
        </p>
      ) : status === "error" || !pick ? (
        <div role="alert" className="flex items-center gap-3 rounded-card border border-line bg-surface p-4 text-sm">
          <span className="flex-1 text-muted">{T.error}</span>
          <button type="button" onClick={retry} className="font-semibold text-primary underline">
            {T.retry}
          </button>
        </div>
      ) : (
        <>
          <TodaySituation pick={pick} />
          {pick.places.length === 0 ? (
            <p className="text-sm text-muted">{T.empty}</p>
          ) : (
            <CardRow label={pick.theme.title}>
              {pick.places.map((p) => (
                <li key={p.id} className="w-64 shrink-0 snap-start">
                  <CoastCard place={p} />
                </li>
              ))}
            </CardRow>
          )}
          <p className="text-xs text-muted">
            {T.sourcePrefix} {pick.sources.join(" · ")}
          </p>
        </>
      )}
    </section>
  );
}

function TodaySituation({ pick }: { pick: NonNullable<ReturnType<typeof useTodayPick>["pick"]> }) {
  const Icon = ICON[pick.theme.key];
  return (
    <div className="flex items-start gap-3 rounded-card bg-primary/10 p-4">
      <span className="flex size-10 shrink-0 items-center justify-center rounded-full bg-primary text-white">
        <Icon size={20} aria-hidden="true" />
      </span>
      <div className="min-w-0 space-y-1.5">
        <ul aria-label={T.situationLabel} className="flex flex-wrap gap-1.5">
          {situationChips(pick).map((c) => (
            <li key={c} className="rounded-pill bg-surface px-2.5 py-0.5 text-xs font-bold text-ink">
              {c}
            </li>
          ))}
        </ul>
        <p className="text-sm text-ink">{pick.theme.reason}</p>
      </div>
    </div>
  );
}
