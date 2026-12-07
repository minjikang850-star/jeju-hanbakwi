"use client";

// "나만의 바당길 만들기" 화면의 상태: 고른 장소 순서(ids) · 코스 이름 · 거리/시간 계산 · 저장/공유.
// 고른 코스는 늘 주소(?ids=…&title=…)에도 적어 둡니다. 그래서 주소를 그대로 보내면 공유가 되고,
// 로그인하러 다녀와도(구글 로그인은 화면을 떠났다 돌아옴) 고른 코스가 남습니다.
import { useCallback, useEffect, useMemo, useState } from "react";
import { useAuth } from "@/components/AuthProvider";
import { ApiError, deleteMyCourse, fetchMyCourses, saveMyCourse } from "@/lib/api";
import { summarizeCourse, type TravelMode } from "@/lib/course";
import {
  addStop,
  buildMyCourse,
  DEFAULT_TIMETABLE,
  loadDraft,
  moveStop,
  pathKm,
  parseAdd,
  parseShared,
  removeStop,
  sortNearest,
  saveDraft,
  setStay,
  type Timetable,
  sharePath,
  type MyCourse,
} from "@/lib/myCourse";
import { MY_COURSE_TEXT } from "@/lib/brand";
import { appendPage } from "@/lib/paging";
import { useCoastPlaces } from "./useCoastPlaces";
import { useRoadRoute } from "./useRoadRoute";
import { useSavedPlaces } from "./useSavedPlaces";

export type SavedStatus = "idle" | "loading" | "ready" | "error";

export function useMyCourse() {
  const { places, status, retry } = useCoastPlaces();
  const auth = useAuth();
  const savedPlaces = useSavedPlaces(); // 찜한 곳(♥) — 지도에 하트로
  const [ids, setIds] = useState<number[]>([]);
  const [title, setTitle] = useState("");
  const [sortNote, setSortNote] = useState<string | null>(null);
  // 시간표 다듬기 (출발 시각 · 장소별 머무는 시간). 이 화면에서만 쓰고 서버에는 저장하지 않음
  const [timetable, setTimetable] = useState<Timetable>(DEFAULT_TIMETABLE);
  const [mode, setMode] = useState<TravelMode>("car"); // 이동수단 (자차 · 대중교통 · 도보)
  const [shared, setShared] = useState(false); // 공유 링크로 들어왔는지 (안내 한 줄)
  const [loaded, setLoaded] = useState(false); // 주소의 코스를 한 번 읽었는지
  const [fitKey, setFitKey] = useState(0); // 코스를 열 때마다 +1 → 지도가 그 코스에 맞춤
  const [active, setActive] = useState<number | null>(null); // 지도에서 고른 장소 번호(id)
  const [message, setMessage] = useState<{ text: string; error: boolean } | null>(null);
  const [saving, setSaving] = useState(false);
  const [saved, setSaved] = useState<MyCourse[]>([]);
  const [savedStatus, setSavedStatus] = useState<SavedStatus>("idle");
  const [savedNext, setSavedNext] = useState<number | null>(null); // 커서 페이징: 다음 묶음 (null 이면 끝)
  const [savedMoreBusy, setSavedMoreBusy] = useState(false);

  // 장소 목록이 오면 주소의 ?ids=…&title=… 를 한 번 읽습니다. (없는 번호는 parseShared 가 뺌)
  useEffect(() => {
    if (status !== "ready" || loaded) return;
    const fromUrl = parseShared(window.location.search, places);
    // 공유 링크(?ids=)가 아니면 이 브라우저에서 만들던 코스로 시작합니다.
    // 장소 상세의 "나만의 바당길에 추가하기"(?add=7)는 거기에 그 곳을 더하고 지도에서 그곳을 보여 줍니다.
    const added = fromUrl.ids.length === 0 ? parseAdd(window.location.search, places) : null;
    const draft = fromUrl.ids.length === 0 ? loadDraft(window.localStorage, places) : [];
    const start = added ? addStop(draft, added) : fromUrl.ids.length > 0 ? fromUrl.ids : draft;
    // 외부(주소 · 저장소)에서 한 번 읽어 오는 일이라 effect 안에서 상태를 정합니다.
    /* eslint-disable react-hooks/set-state-in-effect */
    setIds(start);
    if (added) {
      saveDraft(window.localStorage, start);
      if (start.includes(added)) setActive(added);
      else setMessage({ text: MY_COURSE_TEXT.full, error: true }); // 이미 10곳이라 못 넣음
    }
    if (start.length > 1 && fromUrl.ids.length === 0) setFitKey((n) => n + 1);
    setTitle(fromUrl.title);
    setShared(fromUrl.ids.length > 0);
    if (fromUrl.ids.length > 0) setFitKey((n) => n + 1);
    setLoaded(true);
    /* eslint-enable react-hooks/set-state-in-effect */
  }, [status, loaded, places]);

  // 고를 때마다 주소를 바꿔 둡니다. (뒤로 가기 기록은 늘리지 않음)
  useEffect(() => {
    if (!loaded) return;
    window.history.replaceState(null, "", sharePath(ids, title));
  }, [loaded, ids, title]);

  // 거리·시간: 먼저 직선 어림, 서버가 도로 값을 주면 그 값으로.
  const road = useRoadRoute(ids, mode);
  const course = useMemo(() => buildMyCourse(places, ids, road.route?.legs ?? null, mode, timetable), [places, ids, road.route, mode, timetable]);
  const summary = useMemo(() => summarizeCourse(course), [course]);
  const roadPath = course.basis === "road" ? (road.route?.path ?? null) : null;

  // 로그인했으면 저장한 바당길 목록을 불러옵니다.
  const token = auth.token;
  const loadSaved = useCallback(() => {
    if (!token) return;
    setSavedStatus("loading");
    fetchMyCourses(token)
      .then((page) => {
        setSaved(page.items);
        setSavedNext(page.next_cursor);
        setSavedStatus("ready");
      })
      .catch(() => setSavedStatus("error"));
  }, [token]);

  // "더 보기": 앞 묶음의 next_cursor 다음부터 받아 뒤에 붙입니다.
  async function loadMoreSaved() {
    if (!token || savedNext === null || savedMoreBusy) return;
    setSavedMoreBusy(true);
    try {
      const page = await fetchMyCourses(token, savedNext);
      setSaved((list) => appendPage(list, page.items, (c) => c.id));
      setSavedNext(page.next_cursor);
    } catch (e) {
      setMessage({ text: e instanceof ApiError ? e.message : MY_COURSE_TEXT.savedError, error: true });
    } finally {
      setSavedMoreBusy(false);
    }
  }
  useEffect(() => {
    // 토큰이 생기면(로그인) 서버에서 목록을 불러오는 일이라 effect 에서 부릅니다.
    // eslint-disable-next-line react-hooks/set-state-in-effect
    loadSaved();
  }, [loadSaved]);

  // 고친 코스는 이 브라우저에도 둡니다 (장소 상세에서 "추가하기"로 돌아와도 남게). 공유 링크를 열기만 한 것은 두지 않습니다.
  const change = (next: number[]) => {
    setIds(next);
    setMessage(null);
    setSortNote(null);
    saveDraft(window.localStorage, next);
  };
  const toggle = (id: number) => change(ids.includes(id) ? removeStop(ids, id) : addStop(ids, id));
  const add = (id: number) => change(addStop(ids, id));
  const remove = (id: number) => change(removeStop(ids, id));
  const move = (index: number, dir: -1 | 1) => change(moveStop(ids, index, dir));
  // 가까운 순서로 정리: 바꾼 뒤 얼마나 줄었는지 한 줄로 알려 줍니다 (다른 고치기를 하면 지움)
  const sortNear = () => {
    const next = sortNearest(places, ids);
    const before = pathKm(places, ids);
    change(next);
    setSortNote(next === ids ? MY_COURSE_TEXT.alreadySorted : MY_COURSE_TEXT.sorted(before, pathKm(places, next)));
  };
  const setStart = (start: number) => setTimetable((t) => ({ ...t, start }));
  const changeStay = (id: number, minutes: number) => {
    const place = places.find((p) => p.id === id);
    if (place) setTimetable((t) => setStay(t, place, minutes));
  };
  const resetTimetable = () => setTimetable(DEFAULT_TIMETABLE);
  const clear = () => {
    change([]);
    resetTimetable();
    setTitle("");
    setShared(false);
  };

  const finalTitle = title.trim() || MY_COURSE_TEXT.defaultTitle;

  async function save() {
    if (ids.length === 0) return;
    if (!token) {
      // 로그인하고 돌아오면 주소에 남은 코스를 다시 읽습니다.
      await auth.signInWithGoogle(sharePath(ids, title));
      return;
    }
    setSaving(true);
    try {
      const item = await saveMyCourse(token, finalTitle, ids);
      setSaved((list) => [item, ...list]);
      setSavedStatus("ready");
      setMessage({ text: MY_COURSE_TEXT.saved, error: false });
    } catch (e) {
      setMessage({ text: e instanceof ApiError ? e.message : MY_COURSE_TEXT.savedError, error: true });
    } finally {
      setSaving(false);
    }
  }

  async function share() {
    const url = window.location.origin + sharePath(ids, finalTitle);
    // 휴대폰이면 공유 창(카카오톡 등), 아니면 링크 복사
    if (navigator.share) {
      try {
        await navigator.share({ title: finalTitle, url });
        return;
      } catch (e) {
        if (e instanceof DOMException && e.name === "AbortError") return; // 사용자가 닫음
      }
    }
    try {
      await navigator.clipboard.writeText(url);
      setMessage({ text: MY_COURSE_TEXT.copied, error: false });
    } catch {
      setMessage({ text: MY_COURSE_TEXT.copyFail, error: true });
    }
  }

  function open(item: MyCourse) {
    change(parseShared(`ids=${item.place_ids.join(",")}`, places).ids);
    setTitle(item.title);
    setShared(false);
    setFitKey((n) => n + 1);
    window.scrollTo({ top: 0, behavior: "smooth" });
  }

  async function removeSaved(item: MyCourse) {
    if (!token) return;
    try {
      await deleteMyCourse(token, item.id);
      setSaved((list) => list.filter((x) => x.id !== item.id));
    } catch (e) {
      setMessage({ text: e instanceof ApiError ? e.message : MY_COURSE_TEXT.savedError, error: true });
    }
  }

  return {
    places,
    status,
    retry,
    ids,
    title,
    setTitle,
    mode,
    setMode,
    shared,
    fitKey,
    course,
    summary,
    roadPath,
    roadStatus: road.status,
    active,
    setActive,
    toggle,
    add,
    remove,
    move,
    sortNear,
    sortNote,
    timetable,
    setStart,
    changeStay,
    resetTimetable,
    clear,
    save,
    saving,
    share,
    message,
    loggedIn: Boolean(token),
    authLoading: auth.loading,
    saved,
    savedStatus,
    loadSaved,
    savedHasMore: savedNext !== null,
    savedMoreBusy,
    loadMoreSaved,
    open,
    removeSaved,
    savedPlaces,
  };
}
