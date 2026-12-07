import { describe, expect, it } from "vitest";
import { coverOf, fromApiToday, isSeaPhoto, situationChips, type ApiTodayPick } from "./today";

const WEATHER = { summary: "이슬비", temp: 20, wind: 6.4, rain: true, source: "Open-Meteo", source_url: "https://open-meteo.com/" };

const PICK: ApiTodayPick = {
  date: "2026-12-07",
  season: "겨울",
  time_label: "낮",
  situation: "지금 제주 · 겨울 낮 · 이슬비 20℃ · 바람 6.4m/s",
  weather: WEATHER,
  theme: { key: "shelter", title: "비·바람 피해 즐기는 바다", reason: "…", tag: "카페" },
  places: [
    { id: 1, title: "가는곶 세화", kind: "맛집", area: "동부", address: "", lat: 33.5, lng: 126.8, one_liner: "", tags: ["카페"],
      image_url: "https://example.com/a.jpg", image_credit: "누구 · CC0", image_source_url: "https://example.com/a" },
  ],
  sources: ["바당올레 장소 데이터", "날씨: Open-Meteo"],
};

describe("오늘의 바당 추천 (docs/api.md 의 GET /coast/today)", () => {
  it("서버 장소 모양을 화면 카드 모양으로 바꾼다", () => {
    const pick = fromApiToday(PICK);
    expect(pick.places[0].image?.src).toBe("https://example.com/a.jpg");
    expect(pick.theme.tag).toBe("카페");
  });

  it("지금 상황을 칩으로 — 날씨를 못 받으면 계절 · 시각만", () => {
    expect(situationChips(PICK)).toEqual(["겨울 낮", "이슬비 20℃", "바람 6.4m/s"]);
    expect(situationChips({ ...PICK, weather: null })).toEqual(["겨울 낮"]);
  });

  it("바람 옆에 파도 (섬 둘레 최저~최고, 같으면 하나만)", () => {
    expect(situationChips({ ...PICK, wave: { min_m: 1, max_m: 1.6, level: "high" } })).toEqual(["겨울 낮", "이슬비 20℃", "바람 6.4m/s", "파도 1.0~1.6m"]);
    expect(situationChips({ ...PICK, weather: null, wave: { min_m: 0.4, max_m: 0.4, level: "calm" } })).toEqual(["겨울 낮", "파도 0.4m"]);
  });

  it("메인 카드 사진: 추천에 바다가 있으면 바다 사진, 없으면 추천 장소 사진 중 하나, 아무도 없으면 null", () => {
    const food = fromApiToday(PICK).places[0]; // 맛집 · 사진 있음
    const sea = { ...food, id: 2, kind: "해변" as const };
    const noPhoto = { ...food, id: 3, kind: "해변" as const, image: undefined };
    expect(coverOf({ places: [food, noPhoto, sea] })?.id).toBe(2);
    expect(isSeaPhoto(sea)).toBe(true);
    expect(coverOf({ places: [noPhoto, food] })?.id).toBe(1);
    expect(isSeaPhoto(food)).toBe(false);
    expect(coverOf({ places: [noPhoto] })).toBeNull();
  });
});
