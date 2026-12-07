import { describe, expect, it } from "vitest";
import { coverOf, fromApiToday, situationChips, type ApiTodayPick } from "./today";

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

  it("메인 카드 사진: 바다(맛집 아닌 곳) 사진을 먼저, 없으면 사진 있는 곳, 아무도 없으면 null", () => {
    const base = fromApiToday(PICK).places[0]; // 맛집 · 사진 있음
    const sea = { ...base, id: 2, kind: "해변" as const };
    const noPhoto = { ...base, id: 3, kind: "해변" as const, image: undefined };
    const date = "2026-12-07";
    expect(coverOf({ date, places: [base, noPhoto, sea] })?.id).toBe(2);
    expect(coverOf({ date, places: [noPhoto, base] })?.id).toBe(1);
    expect(coverOf({ date, places: [noPhoto] })).toBeNull();
    // 추천이 모두 가게면 전체 장소의 바다 사진에서 — 날짜가 바뀌면 다른 사진
    const seas = [10, 11, 12].map((id) => ({ ...sea, id }));
    const today = coverOf({ date, places: [base] }, [base, ...seas]);
    const tomorrow = coverOf({ date: "2026-12-08", places: [base] }, [base, ...seas]);
    expect(seas.map((s) => s.id)).toContain(today?.id);
    expect(tomorrow?.id).not.toBe(today?.id);
  });
});
