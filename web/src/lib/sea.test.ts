import { describe, expect, it } from "vitest";
import { seaOfArea, seaSummary, showsSea, tideLine, updatedTime, type SeaArea, type SeaState } from "./sea";

const area = (name: string, wave: number, temp: number, level: SeaArea["wave_level"] = "moderate"): SeaArea => ({
  area: name,
  wave_height_m: wave,
  wave_period_s: 5,
  wave_level: level,
  water_temp_c: temp,
  water_feel: "cool",
  tide: { now_m: 0.1, trend: "rising", next_high: "20:00", next_low: "02:00" },
});

const STATE: SeaState = {
  areas: [area("제주시", 1.0, 17.2), area("동부", 2.6, 19.6, "rough"), area("서부", 1.4, 19.5)],
  updated: "2026-12-07T14:00",
  source: "Open-Meteo Marine",
  source_url: "https://open-meteo.com/",
  tide_url: "https://www.khoa.go.kr/",
};

describe("지금 바다 (docs/api.md 의 GET /coast/sea)", () => {
  it("권역 여러 곳을 범위 한 줄로, 단계는 가장 거친 곳", () => {
    expect(seaSummary(STATE.areas)).toEqual({ wave: "1.0~2.6m", temp: "17~20℃", level: "rough" });
    expect(seaSummary([area("제주시", 1.0, 17.2)])).toEqual({ wave: "1.0m", temp: "17℃", level: "moderate" });
    expect(seaSummary([])).toBeNull();
  });

  it("장소의 권역 바다 찾기", () => {
    expect(seaOfArea(STATE, "동부")?.wave_height_m).toBe(2.6);
    expect(seaOfArea(STATE, "서귀포시")).toBeNull();
    expect(seaOfArea(null, "동부")).toBeNull();
  });

  it("물때 한 줄 — 없는 값은 빼고, 물때를 못 찾으면 안내", () => {
    expect(tideLine(STATE.areas[0].tide)).toBe("물 들어오는 중 · 만조 20:00 · 간조 02:00");
    expect(tideLine({ now_m: 0, trend: "falling", next_high: null, next_low: "03:00" })).toBe("물 빠지는 중 · 간조 03:00");
    expect(tideLine(null)).toContain("바다누리");
  });

  it("기준 시각 · 맛집에는 바다 정보를 보이지 않음", () => {
    expect(updatedTime(STATE.updated)).toBe("14:00");
    expect(showsSea("해변")).toBe(true);
    expect(showsSea("맛집")).toBe(false);
  });
});
