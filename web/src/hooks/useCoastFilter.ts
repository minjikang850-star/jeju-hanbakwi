"use client";

// 해안 화면의 상태(고른 권역·해시태그)와 거른 결과를 한곳에서 관리합니다.
import { useMemo, useState } from "react";
import { countByArea, filterCoast, groupByKind, popularTags, type CoastArea } from "@/lib/coast";
import { useCoastPlaces } from "./useCoastPlaces";

export function useCoastFilter() {
  const { places: all, status, retry } = useCoastPlaces();
  const [area, setArea] = useState<CoastArea | null>(null);
  const [tag, setTag] = useState<string | null>(null);

  const filtered = useMemo(() => filterCoast(all, { area, tag }), [all, area, tag]);

  return {
    status,
    retry,
    area,
    tag,
    // 같은 칩을 다시 누르면 선택을 풉니다.
    toggleArea: (next: CoastArea) => setArea((cur) => (cur === next ? null : next)),
    toggleTag: (next: string) => setTag((cur) => (cur === next ? null : next)),
    reset: () => {
      setArea(null);
      setTag(null);
    },
    total: filtered.length,
    groups: groupByKind(filtered),
    areaCounts: countByArea(all),
    tags: popularTags(all),
  };
}
