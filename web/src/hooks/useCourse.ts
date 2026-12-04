"use client";

// 코스 화면의 상태(시간·권역·테마·동행·몇 번째 코스)를 들고, 바뀔 때마다 코스를 다시 짭니다.
import { useMemo, useState } from "react";
import { popularTags, type CoastArea } from "@/lib/coast";
import { applyRoadLegs, buildCourse, summarizeCourse, type Companion, type Duration, type TravelMode } from "@/lib/course";
import { useCoastPlaces } from "./useCoastPlaces";
import { useRoadRoute } from "./useRoadRoute";

export function useCourse() {
  const { places, status, retry } = useCoastPlaces();
  const [duration, setDuration] = useState<Duration>("하루");
  const [area, setArea] = useState<CoastArea>("동부");
  const [tag, setTag] = useState<string | null>(null);
  const [companion, setCompanion] = useState<Companion | null>(null);
  const [variant, setVariant] = useState(0);
  const [mode, setMode] = useState<TravelMode>("car"); // 이동수단 — 바꿔도 같은 장소로, 시간만 다시 셉니다
  // 일정·지도에서 고른 장소의 순서(0부터). 코스가 바뀌면 고른 것을 풉니다.
  const [active, setActive] = useState<number | null>(null);

  // 1) 직선 어림으로 장소와 순서를 정하고 → 2) 그 순서의 실제 도로 거리·시간을 서버에 물어 시각을 다시 맞춥니다.
  // 도로 정보가 오기 전이거나 못 받으면 직선 어림값 코스를 그대로 보여 줍니다.
  const draft = useMemo(
    () => buildCourse(places, { duration, area, tag, companion, variant, mode }),
    [places, duration, area, tag, companion, variant, mode],
  );
  const road = useRoadRoute(
    useMemo(() => draft.stops.map((s) => s.place.id), [draft]),
    mode,
  );
  const course = useMemo(() => (road.route ? applyRoadLegs(draft, road.route.legs) : draft), [draft, road.route]);
  const summary = useMemo(() => summarizeCourse(course), [course]);
  // 해시태그는 메인 화면(useCoastFilter)과 같은 목록·순서. 맛집 태그를 고르면 식사 칸을 그 맛집으로 채웁니다.
  const tags = useMemo(() => popularTags(places), [places]);

  // 조건을 바꾸면 첫 번째 코스부터 다시 보여 줍니다.
  const change = <T,>(set: (v: T) => void) => (v: T) => {
    set(v);
    setVariant(0);
    setActive(null);
  };

  return {
    status,
    retry,
    duration,
    area,
    tag,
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
    toggleTag: (t: string) => change(setTag)(tag === t ? null : t),
    // 같은 칩을 다시 누르면 "고르지 않음"으로 돌아갑니다.
    toggleCompanion: (who: Companion) => change(setCompanion)(companion === who ? null : who),
    reshuffle: () => {
      setVariant((v) => v + 1);
      setActive(null);
    },
  };
}
