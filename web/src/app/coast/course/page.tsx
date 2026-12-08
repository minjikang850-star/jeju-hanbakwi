"use client";

// "바다 따라 한 바퀴" 코스 짜기. 시간·권역·동행·취향(→ 해시태그 여러 개)을 고르면 해안 명소 → 포구 → 맛집 일정을 만들어 줍니다.
import { Clock, MapPin, RefreshCw, Share2 } from "lucide-react";
import { CourseMapView } from "@/components/CourseMapView";
import { ModeIcon, TravelModePicker } from "@/components/TravelModePicker";
import { CourseTimeline } from "@/components/CourseTimeline";
import { ErrorBox, Loading } from "@/components/States";
import { chip } from "@/components/ui";
import { useCourse } from "@/hooks/useCourse";
import { COAST_AREAS } from "@/lib/coast";
import { COMPANIONS, DURATIONS, formatDuration, tasteSummary } from "@/lib/course";
import { COAST_TEXT, COURSE_TEXT, TRAVEL_TEXT } from "@/lib/brand";

export default function CoursePage() {
  const c = useCourse();
  const { stops, endTime } = c.course;
  const { legs, driveMinutes, driveKm } = c.summary;
  const road = c.course.basis === "road";
  const tasteLine = tasteSummary(c.groups, c.tastes, c.picked);

  // 일정의 번호를 누르면 지도가 화면에 보이도록 올려 준 뒤 그 장소로 옮깁니다. (휴대폰에서는 지도가 위에 있어서)
  const selectFromList = (i: number) => {
    c.select(i);
    document.getElementById("course-map")?.scrollIntoView({ behavior: "smooth", block: "nearest" });
  };

  return (
    <div className="space-y-8">
      <section className="space-y-2">
        <p className="text-sm font-semibold text-secondary">{COURSE_TEXT.eyebrow}</p>
        <h1 className="text-3xl font-extrabold md:text-4xl">{COURSE_TEXT.title}</h1>
        <p className="text-muted">{COURSE_TEXT.subtitle}</p>
      </section>

      <div className="grid gap-8 lg:grid-cols-[20rem_1fr]">
        {/* 고르는 곳. 넓은 화면에서는 옆에 붙어 따라오는데, 태블릿 가로처럼 화면 높이가 낮으면 아래가 잘려서
            화면 높이까지만 쓰고 그 안에서 따로 스크롤되게 함 */}
        <section
          aria-label="코스 조건"
          className="space-y-5 self-start rounded-card border border-line bg-surface p-5 lg:sticky lg:top-20 lg:max-h-[calc(100dvh-6rem)] lg:overflow-y-auto lg:overscroll-contain"
        >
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
          <TravelModePicker mode={c.mode} onChange={c.setMode} />
          {/* 취향 → 그 아래 자세한 해시태그. 해시태그가 너무 많아서 큰 취향부터 묻고, 둘 다 여러 개 고를 수 있습니다. */}
          <div className="space-y-3" role="group" aria-label={COURSE_TEXT.tasteLabel}>
            <h2 className="text-sm font-bold">{COURSE_TEXT.tasteLabel}</h2>
            <div className="grid grid-cols-2 gap-2">
              {c.groups.map((g) => {
                const on = c.tastes.includes(g.key);
                return (
                  <button
                    key={g.key}
                    type="button"
                    onClick={() => c.toggleTaste(g.key)}
                    aria-pressed={on}
                    className={`rounded-card border px-3 py-2 text-left transition-colors ${
                      on ? "border-primary bg-primary text-white" : "border-line bg-surface hover:bg-primary/5"
                    }`}
                  >
                    <span className="block text-sm font-bold">{g.label}</span>
                    <span className={`block text-xs ${on ? "text-white/80" : "text-muted"}`}>{g.hint}</span>
                  </button>
                );
              })}
            </div>
            {c.tastes.length === 0 ? (
              <p className="text-xs text-muted">{COURSE_TEXT.tasteHint}</p>
            ) : (
              <>
                {c.groups
                  .filter((g) => c.tastes.includes(g.key))
                  .map((g) => (
                    <div key={g.key} className="space-y-1.5 rounded-card bg-primary/5 p-3" role="group" aria-label={COURSE_TEXT.tagLabel(g.label)}>
                      <h3 className="text-xs font-bold text-primary">{COURSE_TEXT.tagLabel(g.label)}</h3>
                      <div className="flex flex-wrap gap-1.5">
                        {g.tags.map((t) => (
                          <button
                            key={t}
                            type="button"
                            onClick={() => c.toggleTag(t)}
                            aria-pressed={c.picked.includes(t)}
                            className={chip(c.picked.includes(t))}
                          >
                            #{t}
                          </button>
                        ))}
                      </div>
                    </div>
                  ))}
                <button type="button" onClick={c.clearTastes} className="text-xs font-semibold text-muted underline hover:text-ink">
                  {COURSE_TEXT.clearTastes}
                </button>
              </>
            )}
          </div>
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
                  {tasteLine && <p className="text-sm font-semibold text-primary">{tasteLine}</p>}
                  <p className="text-sm text-muted">함께 가는 순서대로 이어 드렸어요</p>
                </div>
                <div className="flex flex-wrap gap-2">
                  <button
                    type="button"
                    onClick={c.share}
                    className="inline-flex items-center gap-1.5 rounded-pill border border-primary bg-surface px-4 py-2 text-sm font-semibold text-primary hover:bg-primary/5"
                  >
                    <Share2 size={15} aria-hidden="true" />
                    {COURSE_TEXT.share}
                  </button>
                  <button
                    type="button"
                    onClick={c.reshuffle}
                    className="inline-flex items-center gap-1.5 rounded-pill bg-primary px-4 py-2 text-sm font-semibold text-white hover:bg-primary-dark"
                  >
                    <RefreshCw size={15} aria-hidden="true" />
                    {COURSE_TEXT.reshuffle}
                  </button>
                </div>
              </div>
              {c.message && (
                <p role={c.message.error ? "alert" : "status"} className={`text-sm ${c.message.error ? "font-semibold text-secondary" : "text-primary"}`}>
                  {c.message.text}
                </p>
              )}
              {/* 한눈에 보는 합계 */}
              <dl className="grid grid-cols-3 divide-x divide-line rounded-card border border-line bg-surface text-center">
                <Stat icon={<Clock size={16} aria-hidden="true" />} label="일정" value={`${stops[0].time} ~ ${endTime}`} />
                <Stat icon={<MapPin size={16} aria-hidden="true" />} label="들르는 곳" value={`${stops.length}곳`} />
                <Stat
                  icon={<ModeIcon mode={c.mode} size={16} />}
                  label={`${TRAVEL_TEXT.move[c.mode]} 이동 (${road ? "도로" : "직선 어림"})`}
                  value={`${formatDuration(driveMinutes)} · ${driveKm}km`}
                />
              </dl>
              {c.companion && (
                <p className="rounded-card bg-sand px-4 py-3 text-sm font-medium">{COURSE_TEXT.companionHints[c.companion]}</p>
              )}
              <div id="course-map" aria-label={COURSE_TEXT.mapLabel} className="h-72 scroll-mt-20 overflow-hidden rounded-card border border-line md:h-96">
                <CourseMapView stops={stops} legs={legs} roadPath={c.roadPath} active={c.active} onSelect={c.select} />
              </div>
              {/* 거리·시간이 무엇을 기준으로 했는지 늘 밝힙니다. */}
              <p className={`text-xs ${c.roadStatus === "error" ? "font-semibold text-secondary" : "text-muted"}`} aria-live="polite">
                {COURSE_TEXT.roadNote[c.roadStatus]} {TRAVEL_TEXT.note[c.mode]}
              </p>
              <CourseTimeline stops={stops} legs={legs} road={road} mode={c.mode} active={c.active} onSelect={selectFromList} />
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

function Stat({ icon, label, value }: { icon: React.ReactNode; label: string; value: string }) {
  return (
    <div className="flex flex-col items-center gap-0.5 px-2 py-3">
      <dt className="flex items-center gap-1 text-xs text-muted">
        {icon}
        {label}
      </dt>
      <dd className="text-sm font-extrabold md:text-base">{value}</dd>
    </div>
  );
}
