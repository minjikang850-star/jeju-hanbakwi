"use client";

// 관리자 화면(/admin)의 상태: 거르기 · 목록(커서로 "더 보기") · 고치는 중인 장소 · 저장/숨김/되살리기.
// 서버 주소는 lib/api.ts, 입력 검사와 바뀐 칸 계산은 lib/admin.ts 의 순수 함수.
import { useCallback, useEffect, useState } from "react";
import { ApiError, createAdminPlace, fetchAdminPlaces, hideAdminPlace, updateAdminPlace } from "@/lib/api";
import { changedFields, EMPTY_FILTER, EMPTY_FORM, formToBody, replacePlace, toForm, type AdminFilter, type AdminPlace, type PlaceForm } from "@/lib/admin";
import { appendPage } from "@/lib/paging";
import { ADMIN_TEXT as T } from "@/lib/brand";

export type ListStatus = "loading" | "ready" | "error";
/** 고치는 중: null = 닫힘, "new" = 새 장소, 장소 = 그 곳 고치기 */
export type Editing = null | "new" | AdminPlace;

export function useAdminPlaces(token: string | null, enabled: boolean) {
  const [filter, setFilter] = useState<AdminFilter>(EMPTY_FILTER); // 입력 중인 거르기
  const [applied, setApplied] = useState<AdminFilter>(EMPTY_FILTER); // 서버에 보낸 거르기
  const [items, setItems] = useState<AdminPlace[]>([]);
  const [next, setNext] = useState<number | null>(null);
  const [status, setStatus] = useState<ListStatus>("loading");
  const [moreBusy, setMoreBusy] = useState(false);
  const [editing, setEditing] = useState<Editing>(null);
  const [form, setForm] = useState<PlaceForm>(EMPTY_FORM);
  const [errors, setErrors] = useState<Partial<Record<keyof PlaceForm, string>>>({});
  const [saving, setSaving] = useState(false);
  const [message, setMessage] = useState<{ text: string; error: boolean } | null>(null);
  const [reload, setReload] = useState(0);

  // 첫 묶음: 거르기를 적용하거나 "다시 시도"할 때마다 처음부터 받습니다.
  useEffect(() => {
    if (!token || !enabled) return;
    let alive = true;
    // 서버에서 목록을 받아 오는 일이라 effect 에서 상태를 정합니다.
    // eslint-disable-next-line react-hooks/set-state-in-effect
    setStatus("loading");
    fetchAdminPlaces(token, applied)
      .then((page) => {
        if (!alive) return;
        setItems(page.items);
        setNext(page.next_cursor);
        setStatus("ready");
      })
      .catch(() => alive && setStatus("error"));
    return () => {
      alive = false;
    };
  }, [token, enabled, applied, reload]);

  const search = useCallback(() => setApplied({ ...filter }), [filter]);
  const reset = useCallback(() => {
    setFilter(EMPTY_FILTER);
    setApplied(EMPTY_FILTER);
  }, []);
  const retry = useCallback(() => setReload((n) => n + 1), []);

  async function loadMore() {
    if (!token || next === null || moreBusy) return;
    setMoreBusy(true);
    try {
      const page = await fetchAdminPlaces(token, applied, next);
      setItems((list) => appendPage(list, page.items, (p) => p.id));
      setNext(page.next_cursor);
    } catch (e) {
      setMessage({ text: e instanceof ApiError ? e.message : T.loadError, error: true });
    } finally {
      setMoreBusy(false);
    }
  }

  function startNew() {
    setEditing("new");
    setForm(EMPTY_FORM);
    setErrors({});
    setMessage(null);
  }

  function startEdit(place: AdminPlace) {
    setEditing(place);
    setForm(toForm(place));
    setErrors({});
    setMessage(null);
  }

  function close() {
    setEditing(null);
    setErrors({});
  }

  async function save() {
    if (!token || !editing || saving) return;
    const result = formToBody(form);
    if ("errors" in result) {
      setErrors(result.errors);
      return;
    }
    setErrors({});
    setSaving(true);
    try {
      if (editing === "new") {
        const place = await createAdminPlace(token, result.body);
        setItems((list) => [place, ...list.filter((p) => p.id !== place.id)]); // 맨 위에 보여 줌
        setMessage({ text: T.added(place.title), error: false });
      } else {
        const changes = changedFields(editing, result.body);
        if (Object.keys(changes).length === 0) {
          setMessage({ text: T.noChange, error: false });
          setEditing(null);
          return;
        }
        const place = await updateAdminPlace(token, editing.id, changes);
        setItems((list) => replacePlace(list, place, applied));
        setMessage({ text: T.saved(place.title), error: false });
      }
      setEditing(null);
    } catch (e) {
      setMessage({ text: e instanceof ApiError ? e.message : T.actionError, error: true });
    } finally {
      setSaving(false);
    }
  }

  async function setHidden(place: AdminPlace, hidden: boolean) {
    if (!token) return;
    setMessage(null);
    try {
      if (hidden) await hideAdminPlace(token, place.id);
      else await updateAdminPlace(token, place.id, { hidden: false });
      setItems((list) => replacePlace(list, { ...place, hidden }, applied));
      setMessage({ text: hidden ? T.hidden(place.title) : T.restored(place.title), error: false });
    } catch (e) {
      setMessage({ text: e instanceof ApiError ? e.message : T.actionError, error: true });
    }
  }

  return {
    filter, setFilter, search, reset, retry,
    items, status, hasMore: next !== null, moreBusy, loadMore,
    editing, form, setForm, errors, saving, startNew, startEdit, close, save,
    setHidden, message,
  };
}
