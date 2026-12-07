"use client";

// 메인(/) = 해안·포구 화면. 여행 예약 사이트 첫 화면의 흐름을 따릅니다.
// 사진 배너 + 검색 → 오늘의 바당 추천 → 일출·일몰 → 테마 배너 → 권역 사진 카드 → 해시태그 → 종류별 카드
import { ChevronRight } from "lucide-react";
import { useState } from "react";
import { AreaCards } from "@/components/AreaCards";
import { CardRow } from "@/components/CardRow";
import { CoastCard } from "@/components/CoastCard";
import { CoastHero } from "@/components/CoastHero";
import { HaenyeoNote } from "@/components/HaenyeoStory";
import { ErrorBox, Loading } from "@/components/States";
import { SeaToday } from "@/components/SeaToday";
import { SunToday } from "@/components/SunToday";
import { TodayCard } from "@/components/TodayPick";
import { ChipRow } from "@/components/ChipRow";
import { chip } from "@/components/ui";
import { useCoastFilter } from "@/hooks/useCoastFilter";
import { COAST_SECTIONS, tagLabel, type CoastPlace, type CoastSection } from "@/lib/coast";
import { COAST_TEXT } from "@/lib/brand";

// 테마 배너 색. 색은 globals.css 토큰만 씁니다.
// 모든 칸이 같은 모양(토큰 색 → 흰색으로 옅어지는 그라데이션 + 같은 색 테두리)이고 제목은 같은 ink 라서,
// 색이 달라도 한 묶음으로 보입니다. 윗줄은 바다(청록 → 깊은 바다 → 숲), 아랫줄은 땅(노을 → 돌 → 바다 유리 → 모래).
// card = 바탕·테두리, accent = #태그 · 바로가기 글자
const THEME_TONE = {
  primary: { card: "from-primary/25 to-surface border-primary/20", accent: "text-primary" }, // 배·물 체험
  secondary: { card: "from-seaglass/60 to-surface border-seaglass/50", accent: "text-primary-dark" }, // 물가 체험
  haenyeo: { card: "from-primary/40 to-surface border-primary/30", accent: "text-primary-dark" }, // 해녀
  ink: { card: "from-ink/30 to-surface border-ink/20", accent: "text-ink" }, // 지질·풍경
  sunset: { card: "from-jejustone/45 to-surface border-jejustone/35", accent: "text-secondary" }, // 일출·일몰
  stone: { card: "from-secondary/30 to-surface border-secondary/25", accent: "text-secondary" }, // 이야기
  sea: { card: "from-seaglass/40 to-surface border-seaglass/40", accent: "text-ink" }, // 생태
  sand: { card: "from-jejustone/25 to-surface border-jejustone/25", accent: "text-secondary" }, // 포구·맛집
} as const;

const sectionId = (section: CoastSection) => `section-${COAST_SECTIONS.indexOf(section)}`;

// 고른 뒤 결과가 보이도록 결과 머리로 내려 줍니다. (sticky 머리글에 가리지 않게 scroll-mt 를 줌)
function scrollToId(id: string) {
  document.getElementById(id)?.scrollIntoView({ behavior: "smooth", block: "start" });
}

export function CoastMain() {
  const f = useCoastFilter();
  const filtered = Boolean(f.area || f.tag || f.query);

  return (
    <div className="space-y-12">
      <CoastHero
        draft={f.draft}
        onDraft={f.setDraft}
        onSearch={() => {
          f.search();
          scrollToId("results");
        }}
      />

      {/* 오늘의 바당 추천 + 오늘 제주 일출·일몰 + 지금 바다 — "오늘의 제주" 한 상자로 붙이고 같은 바다색으로 맞춥니다.
          추천은 사진 카드 하나만(누르면 /today), 일출·일몰은 누르면 그 명소만 거릅니다. */}
      <div className="overflow-hidden rounded-card border border-line bg-surface">
        <TodayCard />
        <SunToday
          onPick={(tag) => {
            f.pickTag(tag);
            scrollToId("results");
          }}
        />
        <SeaToday />
      </div>

      {/* 테마 배너 — 누르면 그 해시태그로 거르고 결과로 내려갑니다. */}
      <section aria-labelledby="themes-heading" className="space-y-4">
        <h2 id="themes-heading" className="text-xl font-extrabold md:text-2xl">
          {COAST_TEXT.themesHeading}
        </h2>
        {/* 8개를 넓은 화면은 4개씩 2줄, 휴대폰은 2개씩 4줄 */}
        <ul className="grid grid-cols-2 gap-3 md:grid-cols-4">
          {COAST_TEXT.themes.map((t) => (
            <li key={t.tag}>
              <button
                type="button"
                onClick={() => {
                  f.pickTag(t.tag);
                  scrollToId("results");
                }}
                className={`flex h-full w-full flex-col items-start gap-1 rounded-card border bg-linear-to-br p-5 text-left text-ink transition hover:-translate-y-0.5 hover:shadow-md ${THEME_TONE[t.tone].card}`}
              >
                <span className={`text-xs font-bold ${THEME_TONE[t.tone].accent}`}>{tagLabel(t.tag)}</span>
                <span className="text-lg font-extrabold">{t.title}</span>
                <span className="text-sm text-muted">{t.body}</span>
                <span className={`mt-3 inline-flex items-center gap-0.5 rounded-pill bg-surface px-3 py-1 text-xs font-bold shadow-sm ${THEME_TONE[t.tone].accent}`}>
                  {COAST_TEXT.themeCta}
                  <ChevronRight size={14} aria-hidden="true" />
                </span>
              </button>
            </li>
          ))}
        </ul>
      </section>

      <section aria-labelledby="areas-heading" className="space-y-4">
        <h2 id="areas-heading" className="text-xl font-extrabold md:text-2xl">
          {COAST_TEXT.areasHeading}
        </h2>
        <AreaCards
          covers={f.covers}
          counts={f.areaCounts}
          selected={f.area}
          onToggle={(area) => {
            f.toggleArea(area);
            scrollToId("results");
          }}
        />
      </section>

      {/* 결과 — 해시태그 줄과 종류별 카드 */}
      <section id="results" aria-labelledby="results-heading" className="scroll-mt-20 space-y-4">
        <h2 id="results-heading" className="text-xl font-extrabold md:text-2xl">
          {COAST_TEXT.resultsHeading}
        </h2>
        <ChipRow label={COAST_TEXT.tagsHeading}>
          {f.tags.map((t) => (
            <button key={t} type="button" onClick={() => f.toggleTag(t)} aria-pressed={f.tag === t} className={chip(f.tag === t)}>
              #{t}
            </button>
          ))}
        </ChipRow>
        <p className="text-sm text-muted" aria-live="polite">
          {f.query && `"${f.query}" · `}
          {f.area ?? "전체 권역"}
          {f.tag && ` · ${tagLabel(f.tag)}`} — {f.total}곳
          {filtered && (
            <button type="button" onClick={f.reset} className="ml-2 font-semibold text-secondary underline">
              모두 보기
            </button>
          )}
        </p>
        {/* 해녀 테마: 해녀 이야기 짧은 안내 (참고자료 "이야기 한 꼭지") */}
        {f.tag === "해녀" && <HaenyeoNote />}
      </section>

      {f.status === "loading" ? (
        <Loading text={COAST_TEXT.loading} />
      ) : f.status === "error" ? (
        <ErrorBox title={COAST_TEXT.error} hint={COAST_TEXT.errorHint} onRetry={f.retry} />
      ) : f.total === 0 ? (
        <EmptyState onReset={f.reset} />
      ) : (
        COAST_SECTIONS.map((section) => <PlaceSection key={section} section={section} places={f.groups[section]} />)
      )}
    </div>
  );
}

function PlaceSection({ section, places }: { section: CoastSection; places: CoastPlace[] }) {
  // 모든 섹션은 같은 크기 카드를 가로로 넘기는 줄. "전체보기" 를 누르면 그 섹션의 모든 곳을 바둑판으로 펼칩니다.
  const [all, setAll] = useState(false);
  if (places.length === 0) return null;
  const title = COAST_TEXT.sections[section];

  return (
    <section id={sectionId(section)} aria-label={title} className="scroll-mt-20 space-y-4">
      <div className="flex items-baseline justify-between gap-3">
        <h2 className="text-xl font-extrabold">{title}</h2>
        <div className="flex shrink-0 items-baseline gap-3">
          <span className="text-sm text-muted">{places.length}곳</span>
          <button
            type="button"
            onClick={() => {
              // 접을 때는 길게 펼친 목록 아래에 남지 않도록 섹션 머리로 올려 줍니다.
              if (all) scrollToId(sectionId(section));
              setAll(!all);
            }}
            aria-expanded={all}
            aria-label={`${title} ${all ? COAST_TEXT.viewLess : COAST_TEXT.viewAll}`}
            className="inline-flex items-center gap-0.5 text-sm font-semibold text-primary hover:text-primary-dark"
          >
            {all ? COAST_TEXT.viewLess : COAST_TEXT.viewAll}
            <ChevronRight size={16} aria-hidden="true" className={all ? "-rotate-90" : ""} />
          </button>
        </div>
      </div>
      {all ? (
        <ul className="grid grid-cols-1 gap-4 min-[480px]:grid-cols-2 md:grid-cols-3 lg:grid-cols-4">
          {places.map((p) => (
            <li key={p.id}>
              <CoastCard place={p} />
            </li>
          ))}
        </ul>
      ) : (
        <CardRow label={title}>
          {places.map((p) => (
            <li key={p.id} className="w-64 shrink-0 snap-start">
              <CoastCard place={p} />
            </li>
          ))}
        </CardRow>
      )}
    </section>
  );
}

function EmptyState({ onReset }: { onReset: () => void }) {
  return (
    <div className="rounded-card border border-dashed border-line bg-surface px-6 py-12 text-center">
      <p className="font-bold">{COAST_TEXT.empty}</p>
      <button type="button" onClick={onReset} className="mt-4 rounded-pill bg-primary px-4 py-2 text-sm font-semibold text-white hover:bg-primary-dark">
        조건 풀기
      </button>
    </div>
  );
}
