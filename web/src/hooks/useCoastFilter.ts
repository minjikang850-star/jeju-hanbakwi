"use client";

// 메인(해안·포구) 화면의 상태(검색어·권역·해시태그)와 거른 결과를 한곳에서 관리합니다.
import { useMemo, useState } from "react";
import { areaCovers, countByArea, filterCoast, groupByKind, popularTags, type CoastArea } from "@/lib/coast";
import { useCoastPlaces } from "./useCoastPlaces";

export function useCoastFilter() {
  const { places: all, status, retry } = useCoastPlaces();
  const [area, setArea] = useState<CoastArea | null>(null);
  const [tag, setTag] = useState<string | null>(null);
  // draft 는 검색칸에 치는 중인 글자, query 는 "검색하기"를 눌러 실제로 거르는 글자입니다.
  const [draft, setDraft] = useState("");
  const [query, setQuery] = useState("");

  const filtered = useMemo(() => filterCoast(all, { area, tag, query }), [all, area, tag, query]);

  return {
    status,
    retry,
    area,
    tag,
    draft,
    query,
    setDraft,
    search: () => setQuery(draft.trim()),
    // 같은 칩을 다시 누르면 선택을 풉니다.
    toggleArea: (next: CoastArea) => setArea((cur) => (cur === next ? null : next)),
    toggleTag: (next: string) => setTag((cur) => (cur === next ? null : next)),
    // 테마 배너는 "다시 누르면 해제" 가 아니라 항상 그 태그로 맞춥니다.
    pickTag: (next: string) => setTag(next),
    reset: () => {
      setArea(null);
      setTag(null);
      setDraft("");
      setQuery("");
    },
    total: filtered.length,
    groups: groupByKind(filtered),
    areaCounts: countByArea(all),
    covers: areaCovers(all),
    // 큰 배너 사진: 사진이 있는 첫 번째 곳 (없으면 배너가 색 배경만 그림)
    hero: all.find((p) => p.image) ?? null,
    tags: popularTags(all),
  };
}
