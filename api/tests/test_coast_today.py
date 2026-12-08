"""GET /coast/today — 오늘의 바당 추천. 진짜 날씨 · 천문연 서비스는 부르지 않고 가짜로 바꿉니다."""

from datetime import date, datetime

import pytest

from services import sea_state, sun_times, today_pick as tp, weather as w

SUN = {"sunrise": "07:25", "sunset": "17:25"}
CLEAR = {"summary": "맑음", "temp": 12, "wind": 3.0, "rain": False, "source": "Open-Meteo", "source_url": "https://open-meteo.com/"}


def at(month, hour, minute=0, day=7):
    return datetime(2026, month, day, hour, minute, tzinfo=sun_times.KST)


# ---------- 주제 고르기 (순수 함수) ----------

@pytest.mark.parametrize("now, weather, expected", [
    (at(12, 12), {**CLEAR, "rain": True}, "shelter"),        # 비
    (at(7, 12), {**CLEAR, "wind": 12.0, "temp": 28}, "shelter"),  # 센 바람이면 여름 낮이어도
    (at(12, 22), CLEAR, "night"),                             # 일몰 40분 넘어
    (at(12, 5), CLEAR, "night"),                              # 일출 1시간 전보다 이름
    (at(12, 7), CLEAR, "sunrise"),
    (at(12, 15, 30), CLEAR, "sunset"),                        # 일몰 2시간 반 전부터
    (at(12, 12), CLEAR, "scenic"),                            # 겨울 낮
    (at(4, 12), CLEAR, "boat"),                               # 봄 낮
    (at(10, 12), CLEAR, "walk"),                              # 가을 낮
    (at(7, 12), {**CLEAR, "temp": 28}, "swim"),               # 더운 여름 낮
    (at(7, 12), {**CLEAR, "temp": 21}, "walk"),               # 쌀쌀한 여름 낮
    (at(7, 12), None, "swim"),                                # 날씨를 모르면 계절대로
])
def test_choose_theme(now, weather, expected):
    sun = SUN if now.month == 12 else None   # 12월 밖은 달별 어림 시각으로
    assert tp.choose_theme(now, weather, sun) == expected


def test_without_sun_uses_monthly_estimate():
    # 7월 어림 일몰 19:45 → 18시는 해 질 녘, 21시는 밤
    assert tp.choose_theme(at(7, 18), None, None) == "sunset"
    assert tp.choose_theme(at(7, 21), None, None) == "night"


def test_every_theme_has_places_in_real_tags():
    """주제의 태그가 실제 데이터에 쓰는 태그인지 (시드 원본 = 웹 coast-sample.json 이 아닌 DB 태그 목록)"""
    known = {"맛집", "일출·일몰", "지질·풍경", "산책", "노을", "배·물 체험", "카페", "물가 체험", "배 타기", "포구", "해수욕",
             "회", "지질", "한식", "해산물", "이야기", "일출", "흑돼지·고기", "해녀", "국수", "버거·분식", "일식", "양식",
             "생태", "갈치", "해장국", "중식", "드라이브", "베이커리", "서핑", "카약", "스노클링"}
    for theme in tp.THEMES.values():
        assert set(theme["tags"]) <= known and theme["tag"] in theme["tags"]


# ---------- 장소 고르기 ----------

def test_pick_places_rotates_by_day_and_is_stable():
    places = [{"id": i, "tags": ["노을"]} for i in range(1, 11)] + [{"id": 99, "tags": ["회"]}]
    day = date(2026, 12, 7)
    first = [p["id"] for p in tp.pick_places(places, ["노을"], day, 3)]
    assert first == [p["id"] for p in tp.pick_places(places, ["노을"], day, 3)]          # 같은 날은 같게
    nxt = [p["id"] for p in tp.pick_places(places, ["노을"], date(2026, 12, 8), 3)]
    assert nxt != first and len(set(first)) == 3 and 99 not in first + nxt
    assert tp.pick_places(places, ["없는태그"], day) == []


# ---------- 주소 ----------

@pytest.fixture
def outside(monkeypatch):
    """바깥 서비스: 날씨 · 일출·일몰을 가짜로"""
    w.clear_cache()
    sun_times.sun_times.cache_clear()
    SEA = {"areas": [{"wave_height_m": 0.4}, {"wave_height_m": 1.6}], "source": "기상청 해수욕장 관측 · Open-Meteo Marine"}
    state = {"weather": dict(CLEAR), "sun": SUN, "weather_calls": 0, "sea": SEA}

    def fake_weather():
        state["weather_calls"] += 1
        if state["weather"] is None:
            raise w.WeatherUnavailable("꺼짐")
        return {"current": {"temperature_2m": state["weather"]["temp"], "weather_code": 63 if state["weather"]["rain"] else 0,
                            "wind_speed_10m": state["weather"]["wind"], "precipitation": 0}}

    def fake_sun(day):
        if state["sun"] is None:
            raise sun_times.SunUnavailable("꺼짐")
        return {"date": day.isoformat(), "location": "제주", **state["sun"], "source": "한국천문연구원", "source_url": "x"}

    monkeypatch.setattr(w, "fetch_open_meteo", fake_weather)
    def fake_sea():
        if state["sea"] is None:
            raise sea_state.SeaUnavailable("꺼짐")
        return state["sea"]

    monkeypatch.setattr(sun_times, "sun_times", fake_sun)
    monkeypatch.setattr(sea_state, "sea_state", fake_sea)
    yield state
    w.clear_cache()


def test_today_endpoint(client, outside, monkeypatch):
    monkeypatch.setattr(tp, "datetime", type("D", (), {"now": staticmethod(lambda tz=None: at(12, 16))}))
    body = client.get("/coast/today").json()
    assert body["theme"]["key"] == "sunset" and body["theme"]["tag"] == "노을"
    assert body["time_label"] == "해 질 녘" and body["season"] == "겨울"
    assert body["situation"] == "지금 제주 · 겨울 해 질 녘 · 맑음 12℃ · 바람 3m/s · 파도 0.4~1.6m"
    assert body["wave"] == {"min_m": 0.4, "max_m": 1.6, "level": "high"}
    assert "파도: 기상청 해수욕장 관측" in body["sources"]
    assert body["weather"]["summary"] == "맑음"
    assert {p["id"] for p in body["places"]} == {2, 4}       # 가짜 데이터에서 "노을" 태그인 곳
    assert "날씨: Open-Meteo" in body["sources"] and "일출·일몰: 한국천문연구원" in body["sources"]


def test_today_survives_outside_failures(client, outside, monkeypatch):
    outside["weather"] = None
    outside["sun"] = None
    outside["sea"] = None
    monkeypatch.setattr(tp, "datetime", type("D", (), {"now": staticmethod(lambda tz=None: at(12, 12))}))
    response = client.get("/coast/today")
    assert response.status_code == 200
    body = response.json()
    assert body["weather"] is None and body["wave"] is None and body["theme"]["key"] == "scenic"
    assert body["situation"] == "지금 제주 · 겨울 낮"
    assert body["sources"] == ["바당올레 장소 데이터"]


def test_rainy_day_recommends_shelter(client, outside, monkeypatch, repo):
    outside["weather"] = {**CLEAR, "rain": True}
    repo.coast[5]["tags"] = ["시장", "카페"]
    monkeypatch.setattr(tp, "datetime", type("D", (), {"now": staticmethod(lambda tz=None: at(12, 12))}))
    body = client.get("/coast/today").json()
    assert body["theme"]["key"] == "shelter" and body["weather"]["summary"] == "비"
    assert [p["id"] for p in body["places"]] == [6]


def test_hidden_places_are_not_recommended(client, outside, monkeypatch, repo):
    repo.coast[1]["hidden"] = True   # 협재(노을)
    monkeypatch.setattr(tp, "datetime", type("D", (), {"now": staticmethod(lambda tz=None: at(12, 16))}))
    assert [p["id"] for p in client.get("/coast/today").json()["places"]] == [4]


def test_weather_is_cached_for_ten_minutes(outside):
    w.current_weather(now=1000)
    w.current_weather(now=1000 + 599)
    assert outside["weather_calls"] == 1
    w.current_weather(now=1000 + 601)
    assert outside["weather_calls"] == 2


def test_parse_weather_bad_shape():
    with pytest.raises(w.WeatherUnavailable):
        w.parse_weather({"current": {}})


def test_pick_places_mixes_theme_tags():
    places = [{"id": i, "tags": ["카페"]} for i in range(1, 8)] + [{"id": 20, "tags": ["해녀"]}, {"id": 21, "tags": ["이야기", "카페"]}]
    picked = tp.pick_places(places, ["카페", "해녀", "이야기"], date(2026, 12, 7), 4)
    assert len(picked) == 4 and len({p["id"] for p in picked}) == 4
    assert 20 in [p["id"] for p in picked]        # 카페만 4곳이 아니라 해녀도 섞임
