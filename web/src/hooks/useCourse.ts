"use client";

// 코스 화면의 상태(시간·권역·취향·해시태그·동행·몇 번째 코스)를 들고, 바뀔 때마다 코스를 다시 짭니다.
import { useEffect, useMemo, useState } from "react";
import { COURSE_TEXT } from "@/lib/brand";
import { popularTags, type CoastArea } from "@/lib/coast";
import {
  applyRoadLegs,
  buildCourse,
  effectiveTags,
  summarizeCourse,
  tasteGroups,
  type Companion,
  type Duration,
  type TasteKey,
  type TravelMode,
} from "@/lib/course";
import { courseSharePath, parseCourseShare } from "@/lib/courseShare";
import { useCoastPlaces } from "./useCoastPlaces";
import { useRoadRoute } from "./useRoadRoute";

export function useCourse() {
  const { places, status, retry } = useCoastPlaces();
  const [duration, setDuration] = useState<Duration>("하루");
  const [area, setArea] = useState<CoastArea>("동부");
  const [tastes, setTastes] = useState<TasteKey[]>([]); // 고른 취향 (여러 개)
  const [picked, setPicked] = useState<string[]>([]); // 고른 해시태그 (여러 개)
  const [companion, setCompanion] = useState<Companion | null>(null);
  const [variant, setVariant] = useState(0);
  const [mode, setMode] = useState<TravelMode>("car"); // 이동수단 — 바꿔도 같은 장소로, 시간만 다시 셉니다
  // 일정·지도에서 고른 장소의 순서(0부터). 코스가 바뀌면 고른 것을 풉니다.
  const [active, setActive] = useState<number | null>(null);
  const [message, setMessage] = useState<{ text: string; error: boolean } | null>(null);
  // 공유받은 주소(?d=하루&a=서부…)면 그 조건으로 시작합니다. 주소를 읽기 전에는 주소를 덮어쓰지 않습니다.
  const [fromUrl, setFromUrl] = useState(false);

  useEffect(() => {
    const s = parseCourseShare(window.location.search);
    /* eslint-disable react-hooks/set-state-in-effect -- 주소는 브라우저에서만 읽을 수 있어 처음 한 번 옮겨 담습니다 */
    setDuration(s.duration);
    setArea(s.area);
    setTastes(s.tastes);
    setPicked(s.picked);
    setCompanion(s.companion);
    setVariant(s.variant);
    setMode(s.mode);
    setFromUrl(true);
    /* eslint-enable react-hooks/set-state-in-effect */
  }, []);

  // 조건이 바뀔 때마다 주소도 맞춰 두어, 주소창을 그대로 복사해도 같은 코스가 됩니다.
  const sharePath = courseSharePath({ duration, area, tastes, picked, companion, variant, mode });
  useEffect(() => {
    if (fromUrl) window.history.replaceState(null, "", sharePath);
  }, [fromUrl, sharePath]);

  // 1) 직선 어림으로 장소와 순서를 정하고 → 2) 그 순서의 실제 도로 거리·시간을 서버에 물어 시각을 다시 맞춥니다.
  // 도로 정보가 오기 전이거나 못 받으면 직선 어림값 코스를 그대로 보여 줍니다.
  // 취향별 해시태그는 메인 화면과 같은 목록(많이 쓰인 순)을 취향으로 나눈 것
  const groups = useMemo(() => tasteGroups(popularTags(places)), [places]);
  const tags = useMemo(() => effectiveTags(groups, tastes, picked), [groups, tastes, picked]);
  const draft = useMemo(
    () => buildCourse(places, { duration, area, tags, companion, variant, mode }),
    [places, duration, area, tags, companion, variant, mode],
  );
  const road = useRoadRoute(
    useMemo(() => draft.stops.map((s) => s.place.id), [draft]),
    mode,
  );
  const course = useMemo(() => (road.route ? applyRoadLegs(draft, road.route.legs) : draft), [draft, road.route]);
  const summary = useMemo(() => summarizeCourse(course), [course]);

  // 조건을 바꾸면 첫 번째 코스부터 다시 보여 줍니다.
  const restart = () => {
    setVariant(0);
    setActive(null);
  };
  const change = <T,>(set: (v: T) => void) => (v: T) => {
    set(v);
    restart();
  };
  async function share() {
    const url = window.location.origin + sharePath;
    // 휴대폰이면 공유 창(카카오톡 등), 아니면 링크 복사 (나만의 바당길 공유와 같음)
    if (navigator.share) {
      try {
        await navigator.share({ title: COURSE_TEXT.shareTitle, url });
        return;
      } catch (e) {
        if (e instanceof DOMException && e.name === "AbortError") return; // 사용자가 닫음
      }
    }
    try {
      await navigator.clipboard.writeText(url);
      setMessage({ text: COURSE_TEXT.copied, error: false });
    } catch {
      setMessage({ text: COURSE_TEXT.copyFail, error: true });
    }
  }

  const flip = <T,>(list: T[], v: T) => (list.includes(v) ? list.filter((x) => x !== v) : [...list, v]);

  return {
    status,
    retry,
    duration,
    area,
    groups,
    tastes,
    picked,
    // 코스에 실제로 쓰인 해시태그 (취향만 고른 경우 그 취향의 태그 전부)
    tags,
    companion,
    mode,
    setMode,
    course,
    summary,
    roadStatus: road.status,
    // 지도에 그릴 도로 선. 도로 정보가 없으면 null (지도는 장소끼리 잇는 점선을 그림)
    roadPath: course.basis === "road" ? (road.route?.path ?? null) : null,
    active,
    // 같은 장소를 다시 누르면 고른 것을 풉니다.
    select: (i: number) => setActive((cur) => (cur === i ? null : i)),
    setDuration: change(setDuration),
    setArea: change(setArea),
    // 취향을 빼면 그 취향 아래에서 고른 해시태그도 함께 뺍니다.
    toggleTaste: (key: TasteKey) => {
      if (tastes.includes(key)) {
        const own = groups.find((g) => g.key === key)?.tags ?? [];
        setPicked((cur) => cur.filter((t) => !own.includes(t)));
      }
      setTastes((cur) => flip(cur, key));
      restart();
    },
    toggleTag: (t: string) => {
      setPicked((cur) => flip(cur, t));
      restart();
    },
    clearTastes: () => {
      setTastes([]);
      setPicked([]);
      restart();
    },
    // 같은 칩을 다시 누르면 "고르지 않음"으로 돌아갑니다.
    toggleCompanion: (who: Companion) => change(setCompanion)(companion === who ? null : who),
    share,
    message,
    reshuffle: () => {
      setVariant((v) => v + 1);
      setActive(null);
    },
  };
}
