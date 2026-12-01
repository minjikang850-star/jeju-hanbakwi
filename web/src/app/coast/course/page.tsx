"use client";

// "바다 따라 한 바퀴" 코스 짜기. 시간·권역·동행·테마를 고르면 해안 명소 → 포구 → 맛집 일정을 만들어 줍니다.
import { RefreshCw } from "lucide-react";
import { CourseTimeline } from "@/components/CourseTimeline";
import { ErrorBox, Loading } from "@/components/States";
import { chip } from "@/components/ui";
import { useCourse } from "@/hooks/useCourse";
import { COAST_AREAS } from "@/lib/coast";
import { COMPANIONS, DURATIONS } from "@/lib/course";
import { COAST_TEXT, COURSE_TEXT } from "@/lib/brand";

export default function CoursePage() {
  const c = useCourse();
  const { stops, endTime } = c.course;

  return (
    <div className="space-y-8">
      <section className="space-y-2">
        <p className="text-sm font-semibold text-secondary">{COURSE_TEXT.eyebrow}</p>
        <h1 className="text-3xl font-extrabold md:text-4xl">{COURSE_TEXT.title}</h1>
        <p className="text-muted">{COURSE_TEXT.subtitle}</p>
      </section>

      <div className="grid gap-8 lg:grid-cols-[20rem_1fr]">
        {/* 고르는 곳 */}
        <section aria-label="코스 조건" className="space-y-5 self-start rounded-card border border-line bg-surface p-5 lg:sticky lg:top-6">
          <Choice label="얼마나">
            {DURATIONS.map((d) => (
              <button key={d} type="button" onClick={() => c.setDuration(d)} aria-pressed={c.duration === d} className={chip(c.duration === d)}>
                {d} 코스
              </button>
            ))}
          </Choice>
          <Choice label="어디로">
            {COAST_AREAS.map((a) => (
              <button key={a} type="button" onClick={() => c.setArea(a)} aria-pressed={c.area === a} className={chip(c.area === a)}>
                {a}
              </button>
            ))}
          </Choice>
          <Choice label={COURSE_TEXT.companionLabel}>
            {COMPANIONS.map((who) => (
              <button
                key={who}
                type="button"
                onClick={() => c.toggleCompanion(who)}
                aria-pressed={c.companion === who}
                className={chip(c.companion === who)}
              >
                {who}
              </button>
            ))}
          </Choice>
          <Choice label="이런 바다면 좋겠어요 (골라도 되고 안 골라도 돼요)">
            {c.tags.map((t) => (
              <button key={t} type="button" onClick={() => c.toggleTag(t)} aria-pressed={c.tag === t} className={chip(c.tag === t)}>
                #{t}
              </button>
            ))}
          </Choice>
        </section>

        {/* 결과 */}
        <section aria-label="코스" aria-live="polite" className="space-y-4">
          {c.status === "loading" ? (
            <Loading text={COAST_TEXT.loading} />
          ) : c.status === "error" ? (
            <ErrorBox title={COAST_TEXT.error} hint={COAST_TEXT.errorHint} onRetry={c.retry} />
          ) : stops.length === 0 ? (
            <div className="rounded-card border border-dashed border-line bg-surface px-6 py-12 text-center font-bold">{COURSE_TEXT.empty}</div>
          ) : (
            <>
              <div className="flex flex-wrap items-center justify-between gap-3">
                <div>
                  <h2 className="text-xl font-extrabold">
                    {c.area} {c.duration} 코스{c.companion && ` · ${c.companion}`}
                  </h2>
                  <p className="text-sm text-muted">
                    {stops.length}곳 · {stops[0].time} ~ {endTime}
                  </p>
                </div>
                <button
                  type="button"
                  onClick={c.reshuffle}
                  className="inline-flex items-center gap-1.5 rounded-pill bg-primary px-4 py-2 text-sm font-semibold text-white hover:bg-primary-dark"
                >
                  <RefreshCw size={15} aria-hidden="true" />
                  {COURSE_TEXT.reshuffle}
                </button>
              </div>
              {c.companion && (
                <p className="rounded-card bg-sand px-4 py-3 text-sm font-medium">{COURSE_TEXT.companionHints[c.companion]}</p>
              )}
              <CourseTimeline stops={stops} />
            </>
          )}
          <p className="text-xs text-muted">{COURSE_TEXT.notice}</p>
        </section>
      </div>
    </div>
  );
}

function Choice({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <div className="space-y-2" role="group" aria-label={label}>
      <h2 className="text-sm font-bold">{label}</h2>
      <div className="flex flex-wrap gap-2">{children}</div>
    </div>
  );
}
