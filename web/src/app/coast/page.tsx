"use client";

// 해안 명소·포구 화면. 비짓제주 첫 화면의 틀을 따릅니다.
// 큰 배너(제목 + 권역 탭) → 해시태그 줄 → 종류별 섹션(해변·해안 명소는 가로로 넘기고, 포구는 바둑판)
import Link from "next/link";
import { Route, Waves } from "lucide-react";
import { CoastCard } from "@/components/CoastCard";
import { ErrorBox, Loading } from "@/components/States";
import { chip } from "@/components/ui";
import { useCoastFilter } from "@/hooks/useCoastFilter";
import { COAST_AREAS, COAST_KINDS, type CoastKind, type CoastPlace } from "@/lib/coast";
import { COAST_TEXT } from "@/lib/brand";

export default function CoastPage() {
  const f = useCoastFilter();

  return (
    <div className="space-y-10">
      {/* 큰 배너 — 비짓제주의 사진 배너 자리. 권역 탭은 배너 아래쪽 날씨 줄 자리에 둡니다. */}
      <section className="relative -mx-4 overflow-hidden bg-linear-to-br from-secondary to-ink px-6 pb-6 pt-12 text-white md:mx-0 md:rounded-card md:px-10">
        <Waves size={220} className="pointer-events-none absolute -right-10 -top-10 text-white/10" aria-hidden="true" />
        <p className="text-sm font-semibold text-white/80">{COAST_TEXT.eyebrow}</p>
        <h1 className="mt-2 text-3xl font-extrabold md:text-4xl">{COAST_TEXT.title}</h1>
        <p className="mt-2 text-white/85">{COAST_TEXT.subtitle}</p>
        <Link
          href="/coast/course"
          className="mt-5 inline-flex items-center gap-1.5 rounded-pill bg-primary px-4 py-2 text-sm font-semibold text-white hover:bg-primary-dark"
        >
          <Route size={16} aria-hidden="true" />
          {COAST_TEXT.courseLink}
        </Link>

        <div className="mt-8 grid grid-cols-4 gap-2" role="group" aria-label="권역">
          {COAST_AREAS.map((a) => (
            <button
              key={a}
              type="button"
              onClick={() => f.toggleArea(a)}
              aria-pressed={f.area === a}
              className={`rounded-card border px-2 py-3 text-center transition-colors ${
                f.area === a ? "border-white bg-white text-ink" : "border-white/30 hover:bg-white/10"
              }`}
            >
              <span className="block text-sm font-bold">{a}</span>
              <span className="block text-xs opacity-75">{f.areaCounts[a]}곳</span>
            </button>
          ))}
        </div>
      </section>

      {/* 해시태그 줄 — 비짓제주 "요즘 뜨는 콘텐츠" 자리 */}
      <section aria-label="해시태그" className="space-y-3">
        <h2 className="text-lg font-bold">{COAST_TEXT.tagsHeading}</h2>
        <div className="no-scrollbar -mx-4 flex gap-2 overflow-x-auto px-4 py-1">
          {f.tags.map((t) => (
            <button key={t} type="button" onClick={() => f.toggleTag(t)} aria-pressed={f.tag === t} className={chip(f.tag === t)}>
              #{t}
            </button>
          ))}
        </div>
        <p className="text-sm text-muted" aria-live="polite">
          {f.area ?? "전체 권역"}
          {f.tag && ` · #${f.tag}`} — {f.total}곳
          {(f.area || f.tag) && (
            <button type="button" onClick={f.reset} className="ml-2 font-semibold text-secondary underline">
              모두 보기
            </button>
          )}
        </p>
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

      <p className="text-xs text-muted">{COAST_TEXT.notice}</p>
    </div>
  );
}

function KindSection({ kind, places }: { kind: CoastKind; places: CoastPlace[] }) {
  if (places.length === 0) return null;
  const grid = kind === "포구" || kind === "맛집"; // 포구·맛집은 바둑판, 나머지는 가로로 넘기는 줄

  return (
    <section aria-label={kind} className="space-y-4">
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
        <ul className="no-scrollbar -mx-4 flex snap-x scroll-px-4 gap-4 overflow-x-auto px-4 pb-2">
          {places.map((p) => (
            <li key={p.id} className="w-64 shrink-0 snap-start">
              <CoastCard place={p} />
            </li>
          ))}
        </ul>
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
