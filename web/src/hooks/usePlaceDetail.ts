"use client";

// 장소 상세 화면의 상태: 그 장소, 가까운 곳, (일출·일몰 명소면) 오늘 공식 일출·일몰 시각, 공식 여행 정보.
// 목록 화면과 같은 GET /coast 를 써서 가까운 곳까지 한 번에 계산합니다. (100곳이 안 되어 가벼움)
import { useMemo } from "react";
import { nearbyPlaces, sunSpots } from "@/lib/place";
import { useCoastPlaces } from "./useCoastPlaces";
import { useSunTimes } from "./useSunTimes";
import { useTravelInfo } from "./useTravelInfo";

export function usePlaceDetail(id: number) {
  const { places, status, retry } = useCoastPlaces();
  const place = useMemo(() => places.find((p) => p.id === id) ?? null, [places, id]);
  const nearby = useMemo(() => (place ? nearbyPlaces(places, place) : []), [places, place]);
  const spots = place ? sunSpots(place) : [];
  const sun = useSunTimes(spots.length > 0);
  const info = useTravelInfo(place ? place.id : null);
  return { status, retry, place, nearby, spots, sun, info };
}
