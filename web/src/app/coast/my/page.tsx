"use client";

// "나만의 바당길 만들기". 지도·검색에서 가고 싶은 곳을 골라 코스에 넣고, 순서를 바꾸고,
// 이동거리·예상 소요시간을 보고, 저장(로그인)하거나 링크로 공유합니다.
import { useMemo, useState } from "react";
import { Check, Clock, Hourglass, MapPin, Plus, Route, Share2, Shuffle, Trash2 } from "lucide-react";
import { ChipRow } from "@/components/ChipRow";
import { MapLegend } from "@/components/MapLegend";
import { MyCourseMapView } from "@/components/MyCourseMapView";
import { MyCourseStops } from "@/components/MyCourseStops";
import { ModeIcon, TravelModePicker } from "@/components/TravelModePicker";
import { ErrorBox, Loading } from "@/components/States";
import { btnOutline, btnPrimary, card, chip, inputClass } from "@/components/ui";
import { useMyCourse } from "@/hooks/useMyCourse";
import { formatDuration, formatTime } from "@/lib/course";
import { DEFAULT_TIMETABLE, MY_COURSE_MAX, MY_TITLE_MAX, searchPlaces, START_CHOICES } from "@/lib/myCourse";
import { COAST_TEXT, COURSE_TEXT, MY_COURSE_TEXT as T, SAVED_TEXT, TRAVEL_TEXT } from "@/lib/brand";

export default function MyCoursePage() {
  const c = useMyCourse();
  const [query, setQuery] = useState("");
  const results = useMemo(() => searchPlaces(c.places, query), [c.places, query]);
  const { stops } = c.course;
  const { legs, driveKm, driveMinutes, stayMinutes } = c.summary;
  const full = c.ids.length >= MY_COURSE_MAX;

  // 목록에서 장소를 누르면 지도를 보이게 올린 뒤 그곳으로 옮깁니다. (휴대폰에서는 지도가 위에 있어서)
  const selectFromList = (id: number) => {
    c.setActive(id);
    document.getElementById("my-course-map")?.scrollIntoView({ behavior: "smooth", block: "nearest" });
  };

  return (
    <div className="space-y-8">
      <section className="space-y-2">
        <p className="text-sm font-semibold text-secondary">{T.eyebrow}</p>
        <h1 className="text-3xl font-extrabold md:text-4xl">{T.title}</h1>
        <p className="text-muted">{T.subtitle}</p>
      </section>

      {c.status === "loading" ? (
        <Loading text={COAST_TEXT.loading} />
      ) : c.status === "error" ? (
        <ErrorBox title={COAST_TEXT.error} hint={COAST_TEXT.errorHint} onRetry={c.retry} />
      ) : (
        <div className="grid gap-8 lg:grid-cols-[1fr_24rem]">
          {/* 고르는 곳: 지도 + 찾기 */}
          <section aria-label={T.mapLabel} className="space-y-4">
            <div id="my-course-map" className="h-80 scroll-mt-20 overflow-hidden rounded-card border border-line md:h-[28rem]">
              <MyCourseMapView places={c.places} stops={stops} roadPath={c.roadPath} active={c.active} full={full} savedIds={c.savedPlaces.ids} fitKey={c.fitKey} onToggle={c.toggle} />
            </div>
            <MapLegend />
            <p className="text-xs text-muted">{T.mapHint}</p>
            <SavedPlaces c={c} full={full} />

            <div className="space-y-2">
              <label htmlFor="my-search" className="text-sm font-bold">
                {T.searchLabel}
              </label>
              <input
                id="my-search"
                type="search"
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                placeholder={T.searchPlaceholder}
                className={inputClass}
              />
              {query.trim() !== "" &&
                (results.length === 0 ? (
                  <p className="px-1 py-3 text-sm text-muted">{T.noResult}</p>
                ) : (
                  <ul className={`${card} divide-y divide-line`}>
                    {results.map((p) => {
                      const picked = c.ids.includes(p.id);
                      return (
                        <li key={p.id} className="flex items-center gap-3 px-4 py-2.5">
                          <button type="button" onClick={() => c.setActive(p.id)} className="min-w-0 flex-1 text-left">
                            <span className="block truncate font-semibold">{p.title}</span>
                            <span className="block truncate text-xs text-muted">
                              {p.kind} · {p.address}
                            </span>
                          </button>
                          <button
                            type="button"
                            onClick={() => c.add(p.id)}
                            disabled={picked || full}
                            className="inline-flex shrink-0 items-center gap-1 rounded-pill bg-primary px-3 py-1.5 text-xs font-bold text-white hover:bg-primary-dark disabled:bg-line disabled:text-muted"
                          >
                            {!picked && <Plus size={13} aria-hidden="true" />}
                            {picked ? T.added : T.add}
                          </button>
                        </li>
                      );
                    })}
                  </ul>
                ))}
              {full && <p className="text-xs font-semibold text-secondary">{T.full}</p>}
            </div>
          </section>

          {/* 내 코스 */}
          <section aria-label={T.listTitle} aria-live="polite" className="space-y-4 self-start lg:sticky lg:top-20">
            {c.shared && <p className="rounded-card bg-sand px-4 py-3 text-sm font-medium">{T.sharedNote}</p>}
            <div className="flex items-baseline justify-between">
              <h2 className="text-xl font-extrabold">{T.listTitle}</h2>
              <span className="text-sm text-muted">
                {stops.length} / {MY_COURSE_MAX}곳
              </span>
            </div>

            {stops.length === 0 ? (
              <div className="rounded-card border border-dashed border-line bg-surface px-6 py-10 text-center text-sm font-semibold">{T.emptyCourse}</div>
            ) : (
              <>
                <TravelModePicker mode={c.mode} onChange={c.setMode} />
                <dl className="grid grid-cols-2 gap-px overflow-hidden rounded-card border border-line bg-line text-center">
                  <Stat icon={<MapPin size={15} aria-hidden="true" />} label={T.summary.distance} value={`${driveKm}km`} />
                  <Stat icon={<ModeIcon mode={c.mode} />} label={T.summary.drive} value={formatDuration(driveMinutes)} />
                  <Stat icon={<Hourglass size={15} aria-hidden="true" />} label={T.summary.stay} value={formatDuration(stayMinutes)} />
                  <Stat
                    icon={<Clock size={15} aria-hidden="true" />}
                    label={T.summary.total}
                    value={`${formatDuration(driveMinutes + stayMinutes)} (${stops[0].time}~${c.course.endTime})`}
                  />
                </dl>
                <p className={`text-xs ${c.roadStatus === "error" ? "font-semibold text-secondary" : "text-muted"}`}>
                  {T.stayNote} {COURSE_TEXT.roadNote[c.roadStatus]} {TRAVEL_TEXT.note[c.mode]}
                </p>
                {/* 시간표 다듬기: 출발 시각 (머무는 시간은 장소 줄마다) */}
                <div className="flex flex-wrap items-center gap-2">
                  <label htmlFor="my-start" className="text-sm font-bold">
                    {T.startLabel}
                  </label>
                  <select
                    id="my-start"
                    value={c.timetable.start}
                    onChange={(e) => c.setStart(Number(e.target.value))}
                    className="rounded-pill border border-line bg-surface px-3 py-1.5 text-sm font-semibold"
                  >
                    {START_CHOICES.map((m) => (
                      <option key={m} value={m}>
                        {formatTime(m)}
                      </option>
                    ))}
                  </select>
                  {(c.timetable.start !== DEFAULT_TIMETABLE.start || Object.keys(c.timetable.stays).length > 0) && (
                    <button type="button" onClick={c.resetTimetable} className="text-sm font-semibold text-muted hover:text-ink">
                      {T.resetTimetable}
                    </button>
                  )}
                </div>
                {/* 가까운 순서로 정리: 3곳 이상일 때만 의미가 있어 그 전에는 누를 수 없음 */}
                <div className="flex flex-wrap items-center gap-x-3 gap-y-1">
                  <button type="button" onClick={c.sortNear} disabled={stops.length < 3} className={btnOutline}>
                    <Shuffle size={15} aria-hidden="true" />
                    {T.sortNear}
                  </button>
                  <p role="status" className={`text-xs ${c.sortNote ? "font-semibold text-primary" : "text-muted"}`}>
                    {c.sortNote ?? T.sortHint}
                  </p>
                </div>
                <MyCourseStops
                  stops={stops}
                  legs={legs}
                  road={c.course.basis === "road"}
                  mode={c.mode}
                  active={c.active}
                  onSelect={selectFromList}
                  onMove={c.move}
                  onRemove={c.remove}
                  onStay={c.changeStay}
                />

                {/* 저장 · 공유 */}
                <div className={`${card} space-y-3 p-4`}>
                  <label htmlFor="my-title" className="text-sm font-bold">
                    {T.titleLabel}
                  </label>
                  <input
                    id="my-title"
                    value={c.title}
                    maxLength={MY_TITLE_MAX}
                    onChange={(e) => c.setTitle(e.target.value)}
                    placeholder={T.titlePlaceholder}
                    className={inputClass}
                  />
                  <div className="flex flex-wrap gap-2">
                    <button type="button" onClick={c.save} disabled={c.saving || c.authLoading} className={btnPrimary}>
                      <Route size={15} aria-hidden="true" />
                      {c.saving ? T.saving : c.loggedIn ? T.save : T.loginToSave}
                    </button>
                    <button type="button" onClick={c.share} className={btnOutline}>
                      <Share2 size={15} aria-hidden="true" />
                      {T.share}
                    </button>
                    <button type="button" onClick={c.clear} className="ml-auto text-sm font-semibold text-muted hover:text-ink">
                      {T.clear}
                    </button>
                  </div>
                  {c.message && (
                    <p role={c.message.error ? "alert" : "status"} className={`text-sm ${c.message.error ? "font-semibold text-secondary" : "text-primary"}`}>
                      {c.message.text}
                    </p>
                  )}
                </div>
              </>
            )}

            {c.loggedIn && <SavedList c={c} />}
          </section>
        </div>
      )}
    </div>
  );
}

// 찜한 곳(♥): 지도에 하트로 보이고, 여기서 바로 코스에 넣을 수 있습니다.
function SavedPlaces({ c, full }: { c: ReturnType<typeof useMyCourse>; full: boolean }) {
  const s = c.savedPlaces;
  if (!s.loggedIn) return <p className="text-xs text-muted">{SAVED_TEXT.loginHint}</p>;
  const byId = new Map(c.places.map((p) => [p.id, p]));
  const list = s.ids.map((id) => byId.get(id)).filter((p) => p !== undefined);
  return (
    <div className="space-y-2">
      <h2 className="text-sm font-bold">
        <span className="text-heart">♥</span> {SAVED_TEXT.heading} {list.length > 0 && <span className="font-normal text-muted">{list.length}곳</span>}
      </h2>
      {s.status === "loading" ? (
        <p role="status" className="text-xs text-muted">
          {SAVED_TEXT.loading}
        </p>
      ) : s.status === "error" ? (
        <p role="alert" className="text-xs font-semibold text-secondary">
          {SAVED_TEXT.loadError}
        </p>
      ) : list.length === 0 ? (
        <p className="text-xs text-muted">{SAVED_TEXT.empty}</p>
      ) : (
        <ChipRow label={SAVED_TEXT.heading}>
          {list.map((p) => {
            const picked = c.ids.includes(p.id);
            return (
              <button
                key={p.id}
                type="button"
                onClick={() => (picked ? c.setActive(p.id) : c.add(p.id))}
                disabled={!picked && full}
                aria-label={picked ? `${p.title} ${T.added}` : `${p.title} ${T.add}`}
                className={`${chip(picked)} gap-1 disabled:opacity-50`}
              >
                {picked ? <Check size={14} aria-hidden="true" /> : <Plus size={14} aria-hidden="true" />}
                {p.title}
              </button>
            );
          })}
        </ChipRow>
      )}
      {list.length > 0 && <p className="text-xs text-muted">{SAVED_TEXT.mapLegend}</p>}
    </div>
  );
}

function SavedList({ c }: { c: ReturnType<typeof useMyCourse> }) {
  return (
    <div className="space-y-2">
      <h2 className="text-lg font-extrabold">{T.savedTitle}</h2>
      {c.savedStatus === "loading" || c.savedStatus === "idle" ? (
        <p role="status" className="text-sm text-muted">
          {T.savedLoading}
        </p>
      ) : c.savedStatus === "error" ? (
        <div role="alert" className="flex items-center gap-3 text-sm">
          <span className="text-secondary">{T.savedError}</span>
          <button type="button" onClick={c.loadSaved} className="font-semibold underline">
            다시 시도
          </button>
        </div>
      ) : c.saved.length === 0 ? (
        <p className="text-sm text-muted">{T.savedEmpty}</p>
      ) : (
        <ul className={`${card} divide-y divide-line`}>
          {c.saved.map((item) => (
            <li key={item.id} className="flex items-center gap-2 px-4 py-2.5">
              <div className="min-w-0 flex-1">
                <p className="truncate font-semibold">{item.title}</p>
                <p className="text-xs text-muted">
                  {T.places(item.place_ids.length)} · {item.created_at.slice(0, 10)}
                </p>
              </div>
              <button type="button" onClick={() => c.open(item)} className="rounded-pill border border-line px-3 py-1 text-xs font-bold hover:bg-sand">
                {T.open}
              </button>
              <button
                type="button"
                onClick={() => c.removeSaved(item)}
                aria-label={`${item.title} ${T.delete}`}
                className="flex size-7 items-center justify-center rounded-pill text-muted hover:bg-sand hover:text-ink"
              >
                <Trash2 size={14} aria-hidden="true" />
              </button>
            </li>
          ))}
        </ul>
      )}
      {c.savedStatus === "ready" && c.savedHasMore && (
        <button type="button" onClick={c.loadMoreSaved} disabled={c.savedMoreBusy} className="w-full rounded-pill border border-line py-2 text-sm font-bold hover:bg-sand disabled:opacity-50">
          {c.savedMoreBusy ? T.savedMoreLoading : T.savedMore}
        </button>
      )}
    </div>
  );
}

function Stat({ icon, label, value }: { icon: React.ReactNode; label: string; value: string }) {
  return (
    <div className="flex flex-col items-center gap-0.5 bg-surface px-2 py-3">
      <dt className="flex items-center gap-1 text-xs text-muted">
        {icon}
        {label}
      </dt>
      <dd className="text-sm font-extrabold">{value}</dd>
    </div>
  );
}
