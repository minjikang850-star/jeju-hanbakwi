"use client";

// 관리자 화면: 해안·포구 장소 찾기 · 더하기 · 고치기 · 숨기기/되살리기. (docs/api.md 의 /admin)
// 관리자가 아니면 서버가 403 을 돌려주므로, 이 화면은 안내만 보여 줍니다.
import { EyeOff, Info, LogIn, Pencil, Plus, RotateCcw, Search } from "lucide-react";
import { useAuth } from "@/components/AuthProvider";
import { AdminPlaceForm } from "@/components/AdminPlaceForm";
import { Empty, ErrorBox, Loading } from "@/components/States";
import { btnOutline, btnPrimary, card, inputClass } from "@/components/ui";
import { useAdminPlaces } from "@/hooks/useAdminPlaces";
import { useIsAdmin } from "@/hooks/useIsAdmin";
import { COAST_AREAS, COAST_KINDS } from "@/lib/coast";
import type { AdminFilter } from "@/lib/admin";
import { ADMIN_TEXT as T } from "@/lib/brand";

export default function AdminPage() {
  const auth = useAuth();
  const admin = useIsAdmin(auth.token);

  return (
    <div className="mx-auto max-w-4xl space-y-6">
      <section className="space-y-2">
        <h1 className="text-3xl font-extrabold">{T.pageTitle}</h1>
        <p className="text-muted">{T.intro}</p>
      </section>

      {auth.loading ? (
        <Loading />
      ) : !auth.token ? (
        <section className={`${card} space-y-3 p-5`}>
          <h2 className="font-bold">{T.loginTitle}</h2>
          {auth.configured ? (
            <button type="button" onClick={() => auth.signInWithGoogle("/admin")} className={btnPrimary}>
              <LogIn size={18} aria-hidden="true" />
              {T.loginButton}
            </button>
          ) : (
            <p className="flex items-start gap-2 rounded-card bg-sand p-3 text-sm text-muted">
              <Info size={18} className="mt-0.5 shrink-0" aria-hidden="true" />
              {T.notConfigured}
            </p>
          )}
        </section>
      ) : admin.state === "unknown" ? (
        <Loading text={T.checking} />
      ) : admin.state === "error" ? (
        <ErrorBox title={T.checkError} onRetry={admin.retry} />
      ) : admin.state === "no" ? (
        <Empty title={T.denied} hint={T.deniedHint(auth.email)} />
      ) : (
        <PlaceManager token={auth.token} />
      )}
    </div>
  );
}

function PlaceManager({ token }: { token: string }) {
  const a = useAdminPlaces(token, true);
  const setFilter = (change: Partial<AdminFilter>) => a.setFilter({ ...a.filter, ...change });

  return (
    <div className="space-y-4">
      {/* 찾기 · 거르기 */}
      <form
        role="search"
        className={`${card} flex flex-wrap items-end gap-3 p-4`}
        onSubmit={(e) => {
          e.preventDefault();
          a.search();
        }}
      >
        <label className="min-w-48 flex-1 space-y-1 text-sm font-semibold">
          <span>{T.searchLabel}</span>
          <input aria-label={T.searchLabel} value={a.filter.q} onChange={(e) => setFilter({ q: e.target.value })} placeholder={T.searchPlaceholder} maxLength={40} className={inputClass} />
        </label>
        <label className="space-y-1 text-sm font-semibold">
          <span>{T.area}</span>
          <select aria-label={T.area} value={a.filter.area} onChange={(e) => setFilter({ area: e.target.value as AdminFilter["area"] })} className={inputClass}>
            <option value="">{T.all}</option>
            {COAST_AREAS.map((x) => (
              <option key={x}>{x}</option>
            ))}
          </select>
        </label>
        <label className="space-y-1 text-sm font-semibold">
          <span>{T.kind}</span>
          <select aria-label={T.kind} value={a.filter.kind} onChange={(e) => setFilter({ kind: e.target.value as AdminFilter["kind"] })} className={inputClass}>
            <option value="">{T.all}</option>
            {COAST_KINDS.map((x) => (
              <option key={x}>{x}</option>
            ))}
          </select>
        </label>
        <label className="space-y-1 text-sm font-semibold">
          <span>{T.hiddenFilter}</span>
          <select aria-label={T.hiddenFilter} value={a.filter.hidden} onChange={(e) => setFilter({ hidden: e.target.value as AdminFilter["hidden"] })} className={inputClass}>
            {(["", "false", "true"] as const).map((x) => (
              <option key={x} value={x}>
                {T.hiddenOptions[x]}
              </option>
            ))}
          </select>
        </label>
        <button type="submit" className={btnPrimary}>
          <Search size={16} aria-hidden="true" />
          {T.search}
        </button>
        <button type="button" onClick={a.reset} className={btnOutline}>
          {T.reset}
        </button>
      </form>

      <div className="flex flex-wrap items-center justify-between gap-2">
        {a.message ? (
          <p role={a.message.error ? "alert" : "status"} className={`text-sm font-semibold ${a.message.error ? "text-secondary" : "text-primary"}`}>
            {a.message.text}
          </p>
        ) : (
          <span />
        )}
        {a.editing === null && (
          <button type="button" onClick={a.startNew} className={btnOutline}>
            <Plus size={16} aria-hidden="true" />
            {T.add}
          </button>
        )}
      </div>

      {a.editing !== null && (
        <AdminPlaceForm
          heading={a.editing === "new" ? T.formNew : T.formEdit(a.editing.title)}
          form={a.form}
          errors={a.errors}
          saving={a.saving}
          onChange={a.setForm}
          onSave={a.save}
          onClose={a.close}
        />
      )}

      {/* 목록 (커서로 "더 보기") */}
      {a.status === "loading" ? (
        <Loading text={T.loading} />
      ) : a.status === "error" ? (
        <ErrorBox title={T.loadError} onRetry={a.retry} />
      ) : a.items.length === 0 ? (
        <Empty title={T.empty} hint={T.emptyHint} />
      ) : (
        <>
          <ul className={`${card} divide-y divide-line`}>
            {a.items.map((p) => (
              <li key={p.id} className={`flex flex-wrap items-center gap-3 px-4 py-3 ${p.hidden ? "bg-sand/60" : ""}`}>
                <div className="min-w-0 flex-1">
                  <p className="flex items-center gap-2 font-semibold">
                    <span className="text-xs text-muted">#{p.id}</span>
                    <span className="truncate">{p.title}</span>
                    {p.hidden && <span className="rounded-pill bg-jejustone px-2 py-0.5 text-xs font-bold text-white">{T.hiddenBadge}</span>}
                  </p>
                  <p className="truncate text-xs text-muted">
                    {p.kind} · {p.area}
                    {p.address && ` · ${p.address}`}
                    {p.source === "admin" && ` · ${T.sourceAdmin}`}
                  </p>
                </div>
                <button type="button" onClick={() => a.startEdit(p)} className="inline-flex items-center gap-1 rounded-pill border border-line px-3 py-1 text-xs font-bold hover:bg-sand">
                  <Pencil size={12} aria-hidden="true" />
                  {T.edit}
                </button>
                {p.hidden ? (
                  <button type="button" onClick={() => a.setHidden(p, false)} className="inline-flex items-center gap-1 rounded-pill border border-line px-3 py-1 text-xs font-bold hover:bg-sand">
                    <RotateCcw size={12} aria-hidden="true" />
                    {T.restore}
                  </button>
                ) : (
                  <button
                    type="button"
                    onClick={() => window.confirm(T.hideConfirm(p.title)) && a.setHidden(p, true)}
                    className="inline-flex items-center gap-1 rounded-pill border border-line px-3 py-1 text-xs font-bold text-secondary hover:bg-sand"
                  >
                    <EyeOff size={12} aria-hidden="true" />
                    {T.hide}
                  </button>
                )}
              </li>
            ))}
          </ul>
          {a.hasMore ? (
            <div className="flex justify-center">
              <button type="button" onClick={a.loadMore} disabled={a.moreBusy} className={btnOutline}>
                {a.moreBusy ? T.moreLoading : T.more}
              </button>
            </div>
          ) : (
            <p className="text-center text-xs text-muted">{T.end}</p>
          )}
        </>
      )}
    </div>
  );
}
