"use client";

// 메인(/) = 해안·포구 화면. 여행 예약 사이트 첫 화면의 흐름을 따릅니다.
// 사진 배너 + 검색 → 종류 아이콘 줄 → 테마 배너 → 권역 사진 카드 → 해시태그 → 종류별 카드
import Link from "next/link";
import { Anchor, ChevronRight, Mountain, Route, Utensils, Waves, type LucideIcon } from "lucide-react";
import { AreaCards } from "@/components/AreaCards";
import { CardRow } from "@/components/CardRow";
import { CoastCard } from "@/components/CoastCard";
import { CoastHero } from "@/components/CoastHero";
import { HaenyeoNote } from "@/components/HaenyeoStory";
import { ErrorBox, Loading } from "@/components/States";
import { SunToday } from "@/components/SunToday";
import { chip } from "@/components/ui";
import { useCoastFilter } from "@/hooks/useCoastFilter";
import { COAST_KINDS, type CoastKind, type CoastPlace } from "@/lib/coast";
import { COAST_TEXT } from "@/lib/brand";

// 색은 globals.css 토큰만 씁니다. (옅은 바탕 = 토큰 색에 투명도)
const KIND_ICON: Record<CoastKind, { Icon: LucideIcon; tone: string }> = {
  해변: { Icon: Waves, tone: "bg-seaglass/30 text-primary" },
  "해안 명소": { Icon: Mountain, tone: "bg-jejustone/15 text-secondary" },
  포구: { Icon: Anchor, tone: "bg-primary/10 text-primary-dark" },
  맛집: { Icon: Utensils, tone: "bg-ink/10 text-ink" },
};

const THEME_TONE = {
  primary: "bg-jejustone/15 text-secondary", // 노을: 따뜻한 jeju stone
  secondary: "bg-seaglass/25 text-primary-dark", // 해수욕: sea glass
  ink: "bg-ink/5 text-ink", // 일출: forest green
  haenyeo: "bg-primary/10 text-primary", // 해녀: deep ocean
  stone: "bg-jejustone/25 text-ink", // 이야기: jeju stone
  sea: "bg-seaglass/40 text-ink", // 생태: sea glass
  sand: "border border-line bg-surface text-ink", // 먹거리·포구
} as const;

const kindId = (kind: CoastKind) => `kind-${COAST_KINDS.indexOf(kind)}`;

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

      {/* 종류 아이콘 줄 — 누르면 그 종류 섹션으로 내려갑니다. 마지막 칸은 코스 짜기 */}
      <nav aria-label="종류" className="grid grid-cols-5 gap-2">
        {COAST_KINDS.map((kind) => {
          const { Icon, tone } = KIND_ICON[kind];
          return (
            <a key={kind} href={`#${kindId(kind)}`} className="flex flex-col items-center gap-2 rounded-card py-2 text-center hover:bg-surface">
              <span className={`flex size-12 items-center justify-center rounded-2xl md:size-14 ${tone}`}>
                <Icon size={24} aria-hidden="true" />
              </span>
              <span className="text-xs font-semibold md:text-sm">{kind}</span>
            </a>
          );
        })}
        <Link href="/coast/course" className="flex flex-col items-center gap-2 rounded-card py-2 text-center hover:bg-surface">
          <span className="flex size-12 items-center justify-center rounded-2xl bg-primary text-white md:size-14">
            <Route size={24} aria-hidden="true" />
          </span>
          <span className="text-xs font-semibold md:text-sm">{COAST_TEXT.courseMenu}</span>
        </Link>
      </nav>

      {/* 오늘 제주 일출·일몰 (한국천문연구원) — 누르면 일출·일몰 명소만 거릅니다. */}
      <SunToday
        onPick={(tag) => {
          f.pickTag(tag);
          scrollToId("results");
        }}
      />

      {/* 테마 배너 — 누르면 그 해시태그로 거르고 결과로 내려갑니다. */}
      <section aria-labelledby="themes-heading" className="space-y-4">
        <h2 id="themes-heading" className="text-xl font-extrabold md:text-2xl">
          {COAST_TEXT.themesHeading}
        </h2>
        <ul className="no-scrollbar -mx-4 flex snap-x gap-3 overflow-x-auto px-4 pb-1 md:mx-0 md:grid md:grid-cols-4 md:px-0">
          {COAST_TEXT.themes.map((t) => (
            <li key={t.tag} className="w-72 shrink-0 snap-start md:w-auto">
              <button
                type="button"
                onClick={() => {
                  f.pickTag(t.tag);
                  scrollToId("results");
                }}
                className={`flex h-full w-full flex-col items-start gap-1 rounded-card p-5 text-left transition hover:brightness-95 ${THEME_TONE[t.tone]}`}
              >
                <span className="text-xs font-bold opacity-80">#{t.tag}</span>
                <span className="text-lg font-extrabold">{t.title}</span>
                <span className="text-sm opacity-80">{t.body}</span>
                <span className="mt-3 inline-flex items-center gap-0.5 rounded-pill bg-surface px-3 py-1 text-xs font-bold">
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
        <div className="no-scrollbar -mx-4 flex gap-2 overflow-x-auto px-4 py-1" role="group" aria-label={COAST_TEXT.tagsHeading}>
          {f.tags.map((t) => (
            <button key={t} type="button" onClick={() => f.toggleTag(t)} aria-pressed={f.tag === t} className={chip(f.tag === t)}>
              #{t}
            </button>
          ))}
        </div>
        <p className="text-sm text-muted" aria-live="polite">
          {f.query && `"${f.query}" · `}
          {f.area ?? "전체 권역"}
          {f.tag && ` · #${f.tag}`} — {f.total}곳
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
        COAST_KINDS.map((kind) => <KindSection key={kind} kind={kind} places={f.groups[kind]} />)
      )}
    </div>
  );
}

function KindSection({ kind, places }: { kind: CoastKind; places: CoastPlace[] }) {
  if (places.length === 0) return null;
  const grid = kind === "포구" || kind === "맛집"; // 포구·맛집은 바둑판, 나머지는 가로로 넘기는 줄

  return (
    <section id={kindId(kind)} aria-label={kind} className="scroll-mt-20 space-y-4">
      <div className="flex items-baseline justify-between">
        <h2 className="text-xl font-extrabold">{COAST_TEXT.sections[kind]}</h2>
        <span className="text-sm text-muted">{places.length}곳</span>
      </div>
      {grid ? (
        <ul className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {places.map((p) => (
            <li key={p.id}>
              <CoastCard place={p} wide />
            </li>
          ))}
        </ul>
      ) : (
        <CardRow label={COAST_TEXT.sections[kind]}>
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
