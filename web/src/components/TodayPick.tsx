"use client";

// "오늘의 바당 추천". 서버가 지금 시각 · 계절 · 날씨 · 일출·일몰로 고른 주제를 보여 줍니다.
// 메인에는 자리를 적게 차지하도록 사진 카드 하나(TodayCard)만 두고, 누르면 /today 에서 추천 장소를 모두 봅니다.
// 서버가 꺼져 있으면 이 칸만 짧은 안내와 "다시 시도"로 바뀌고, 메인의 나머지는 그대로입니다.
import Image from "next/image";
import Link from "next/link";
import { ChevronRight, CloudRain, Moon, Sparkles, Sun, Sunrise, Sunset, Waves, Wind, type LucideIcon } from "lucide-react";
import { useTodayPick } from "@/hooks/useTodayPick";
import { coverOf, isSeaPhoto, situationChips, type TodayPick, type TodayThemeKey } from "@/lib/today";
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

/** 불러오는 중 · 오류 안내. 메인 카드와 /today 화면이 함께 씁니다. */
export function TodayStatus({ status, retry, boxed = true }: { status: "loading" | "error"; retry: () => void; boxed?: boolean }) {
  const box = boxed ? "rounded-card border border-line bg-surface" : ""; // 메인에서는 바깥 상자가 테두리를 그림
  return status === "loading" ? (
    <p role="status" className={`${box} p-4 text-sm text-muted`}>
      {T.loading}
    </p>
  ) : (
    <div role="alert" className={`${box} flex items-center gap-3 p-4 text-sm`}>
      <span className="flex-1 text-muted">{T.error}</span>
      <button type="button" onClick={retry} className="font-semibold text-primary underline">
        {T.retry}
      </button>
    </div>
  );
}

/** 지금 상황 칩 + 주제 이유. 아이콘은 주제마다 다릅니다. */
export function TodaySituation({ pick, onTint = false }: { pick: TodayPick; onTint?: boolean }) {
  const Icon = ICON[pick.theme.key];
  return (
    <div className="flex items-start gap-3">
      <span className="flex size-9 shrink-0 items-center justify-center rounded-full bg-primary text-white">
        <Icon size={18} aria-hidden="true" />
      </span>
      <div className="min-w-0 space-y-1.5">
        <ul aria-label={T.situationLabel} className="flex flex-wrap gap-1.5">
          {situationChips(pick).map((c) => (
            <li key={c} className={`rounded-pill px-2.5 py-0.5 text-xs font-bold text-ink ${onTint ? "bg-surface" : "bg-primary/10"}`}>
              {c}
            </li>
          ))}
        </ul>
        <p className="text-sm text-ink">{pick.theme.reason}</p>
      </div>
    </div>
  );
}

/** 메인 배너 아래의 사진 카드 한 장. 카드 전체가 /today 로 가는 링크입니다. 테두리는 바깥 상자(CoastMain)가 그립니다. */
export function TodayCard() {
  const { pick, status, retry } = useTodayPick();
  if (status !== "ready" || !pick) return <TodayStatus status={status === "loading" ? "loading" : "error"} retry={retry} boxed={false} />;

  const cover = coverOf(pick);
  // 납작한 칸에 바다 사진을 꽉 채우면 하늘만 남기 쉬워, 수평선 아래(바다)가 보이도록 아래쪽에 맞춥니다.
  const position = cover && isSeaPhoto(cover) ? "object-[50%_70%]" : "object-center";
  return (
    <Link
      href="/today"
      aria-labelledby="today-heading"
      className="group flex flex-col transition-colors hover:bg-primary/5 sm:flex-row"
    >
      {/* 사진은 추천 장소 안에서: 바다가 있으면 바다 사진, 없으면 장소 사진. 사진이 없으면 바다색 그라데이션 */}
      <div className="relative h-36 shrink-0 bg-linear-to-br from-primary to-seaglass sm:h-auto sm:w-2/5">
        {cover?.image && (
          <Image src={cover.image.src} alt={cover.title} fill sizes="(min-width: 640px) 40vw, 100vw" className={`object-cover ${position}`} />
        )}
        <span className="absolute left-3 top-3 inline-flex items-center gap-1 rounded-md bg-primary px-2 py-0.5 text-xs font-bold text-white">
          <Sparkles size={13} aria-hidden="true" />
          {T.eyebrow}
        </span>
        {cover?.image && (
          <span className="absolute bottom-1.5 right-2 rounded bg-ink/50 px-1.5 text-[10px] text-white/90">
            사진: {cover.title} · {cover.image.author}
          </span>
        )}
      </div>
      <div className="flex flex-1 flex-col gap-3 p-4 md:p-5">
        <h2 id="today-heading" className="text-lg font-extrabold md:text-xl">
          {pick.theme.title}
        </h2>
        <TodaySituation pick={pick} />
        {pick.places.length > 0 && (
          <span className="mt-auto inline-flex items-center gap-0.5 self-end text-sm font-semibold text-primary group-hover:underline">
            {T.open(pick.places.length)}
            <ChevronRight size={16} aria-hidden="true" />
          </span>
        )}
      </div>
    </Link>
  );
}
