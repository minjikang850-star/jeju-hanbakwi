"""GET /coast/sea — 바깥 서비스는 부르지 않고 fetch_marine 만 가짜로 바꿔 확인합니다."""

import pytest

from services import sea_state
from services.sea_state import SeaUnavailable, find_tide, water_feel, wave_level

# 13시가 지금, 해수면은 15시에 가장 높고(만조) 21시에 가장 낮음(간조)
TIMES = [f"2026-12-07T{h:02d}:00" for h in range(12, 24)]
LEVELS = [0.0, 0.1, 0.3, 0.5, 0.3, 0.1, -0.1, -0.3, -0.5, -0.6, -0.4, -0.2]


def point(wave=1.02, temp=17.2):
    return {
        "current": {"time": "2026-12-07T13:00", "wave_height": wave, "wave_period": 4.9,
                    "sea_surface_temperature": temp, "sea_level_height_msl": 0.1},
        "hourly": {"time": TIMES, "sea_level_height_msl": LEVELS},
    }


@pytest.fixture(autouse=True)
def fresh_cache():
    sea_state.clear_cache()
    yield
    sea_state.clear_cache()


def test_단계_나누기():
    assert [wave_level(h) for h in (0.3, 0.5, 1.4, 1.5, 2.5)] == ["calm", "moderate", "moderate", "high", "rough"]
    assert [water_feel(t) for t in (15, 18, 22.9, 23)] == ["cold", "cool", "cool", "warm"]


def test_물때_다음_만조_간조_찾기():
    tide = find_tide(TIMES, LEVELS, "2026-12-07T13:00")
    assert tide == {"now_m": 0.1, "trend": "rising", "next_high": "15:00", "next_low": "21:00"}


def test_물때_지금이_마지막_시각이면_없음():
    assert find_tide(TIMES, LEVELS, "2026-12-07T23:00") is None


def test_권역별_바다_상태(client, monkeypatch):
    calls = []
    monkeypatch.setattr(sea_state, "fetch_marine", lambda: calls.append(1) or [point(), point(2.7, 24), point(), point()])
    body = client.get("/coast/sea").json()
    assert [a["area"] for a in body["areas"]] == ["제주시", "동부", "서귀포시", "서부"]
    first, east = body["areas"][0], body["areas"][1]
    assert first["wave_height_m"] == 1.0 and first["wave_level"] == "moderate"
    assert first["water_temp_c"] == 17.2 and first["water_feel"] == "cold"
    assert first["tide"]["next_high"] == "15:00"
    assert east["wave_level"] == "rough" and east["water_feel"] == "warm"
    assert body["updated"] == "2026-12-07T13:00" and body["tide_url"].startswith("https://")

    client.get("/coast/sea")
    assert len(calls) == 1, "30분 안에는 다시 묻지 않음"


def test_모양이_틀린_권역만_빠짐(client, monkeypatch):
    monkeypatch.setattr(sea_state, "fetch_marine", lambda: [point(), {"current": {}}, point(), point()])
    areas = client.get("/coast/sea").json()["areas"]
    assert [a["area"] for a in areas] == ["제주시", "서귀포시", "서부"]


def test_서비스가_답하지_않으면_503(client, monkeypatch):
    def broken():
        raise SeaUnavailable("꺼짐")

    monkeypatch.setattr(sea_state, "fetch_marine", broken)
    response = client.get("/coast/sea")
    assert response.status_code == 503
    assert "바다 정보" in response.json()["detail"]
