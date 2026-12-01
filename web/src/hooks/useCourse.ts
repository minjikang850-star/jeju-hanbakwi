"use client";

// 코스 화면의 상태(시간·권역·테마·동행·몇 번째 코스)를 들고, 바뀔 때마다 코스를 다시 짭니다.
import { useMemo, useState } from "react";
import { popularTags, type CoastArea } from "@/lib/coast";
import { buildCourse, type Companion, type Duration } from "@/lib/course";
import { useCoastPlaces } from "./useCoastPlaces";

export function useCourse() {
  const { places, status, retry } = useCoastPlaces();
  const [duration, setDuration] = useState<Duration>("하루");
  const [area, setArea] = useState<CoastArea>("동부");
  const [tag, setTag] = useState<string | null>(null);
  const [companion, setCompanion] = useState<Companion | null>(null);
  const [variant, setVariant] = useState(0);

  const course = useMemo(
    () => buildCourse(places, { duration, area, tag, companion, variant }),
    [places, duration, area, tag, companion, variant],
  );
  // 테마 칩은 구경할 곳의 태그만 씁니다. (맛집 태그 "카페"·"시장"은 코스의 테마가 아니라서)
  const tags = useMemo(() => popularTags(places.filter((p) => p.kind !== "맛집")), [places]);

  // 조건을 바꾸면 첫 번째 코스부터 다시 보여 줍니다.
  const change = <T,>(set: (v: T) => void) => (v: T) => {
    set(v);
    setVariant(0);
  };

  return {
    status,
    retry,
    duration,
    area,
    tag,
    tags,
    companion,
    course,
    setDuration: change(setDuration),
    setArea: change(setArea),
    toggleTag: (t: string) => change(setTag)(tag === t ? null : t),
    // 같은 칩을 다시 누르면 "고르지 않음"으로 돌아갑니다.
    toggleCompanion: (who: Companion) => change(setCompanion)(companion === who ? null : who),
    reshuffle: () => setVariant((v) => v + 1),
  };
}
