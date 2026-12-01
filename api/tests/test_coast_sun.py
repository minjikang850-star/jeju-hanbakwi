"""GET /coast/sun — 한국천문연구원 일출·일몰. 진짜 공공데이터포털은 부르지 않고 fetch_kasi 를 가짜로 바꿉니다."""

from datetime import date

import pytest

from services import sun_times as sun

# 공공데이터포털 응답 모양 (시각 뒤에 공백이 붙어 오는 것까지 흉내)
OK_XML = """<?xml version="1.0" encoding="UTF-8"?>
<response><header><resultCode>00</resultCode><resultMsg>NORMAL SERVICE.</resultMsg></header>
<body><items><item><locdate>20261201</locdate><location>제주</location>
<sunrise>0724  </sunrise><sunset>1725  </sunset></item></items></body></response>"""

KEY_ERROR_XML = """<OpenAPI_ServiceResponse><cmmMsgHeader><errMsg>SERVICE ERROR</errMsg>
<returnAuthMsg>SERVICE_KEY_IS_NOT_REGISTERED_ERROR</returnAuthMsg><returnReasonCode>30</returnReasonCode>
</cmmMsgHeader></OpenAPI_ServiceResponse>"""


@pytest.fixture(autouse=True)
def fresh_cache():
    sun.sun_times.cache_clear()
    yield
    sun.sun_times.cache_clear()


def test_sun_times_for_date(client, monkeypatch):
    asked = []
    monkeypatch.setattr(sun, "fetch_kasi", lambda day: asked.append(day) or OK_XML)
    body = client.get("/coast/sun", params={"date": "2026-12-01"}).json()
    assert body == {
        "date": "2026-12-01",
        "location": "제주",
        "sunrise": "07:24",
        "sunset": "17:25",
        "source": "한국천문연구원",
        "source_url": "https://astro.kasi.re.kr/life/pageView/9",
    }
    assert asked == [date(2026, 12, 1)]


def test_without_date_uses_today_in_korea(client, monkeypatch):
    monkeypatch.setattr(sun, "fetch_kasi", lambda day: OK_XML)
    monkeypatch.setattr("routers.coast.today_kst", lambda: date(2026, 12, 25))
    assert client.get("/coast/sun").json()["date"] == "2026-12-25"


def test_same_date_is_asked_once(client, monkeypatch):
    asked = []
    monkeypatch.setattr(sun, "fetch_kasi", lambda day: asked.append(day) or OK_XML)
    client.get("/coast/sun", params={"date": "2026-12-01"})
    client.get("/coast/sun", params={"date": "2026-12-01"})
    assert len(asked) == 1


def test_bad_date_is_422(client):
    assert client.get("/coast/sun", params={"date": "12월 1일"}).status_code == 422


def test_key_error_is_503(client, monkeypatch):
    monkeypatch.setattr(sun, "fetch_kasi", lambda day: KEY_ERROR_XML)
    response = client.get("/coast/sun", params={"date": "2026-12-01"})
    assert response.status_code == 503
    assert response.json()["detail"] == "일출·일몰 시각을 지금 가져올 수 없습니다."


def test_missing_key_is_503_without_calling_out(client, monkeypatch):
    monkeypatch.setattr(sun.settings, "kasi_api_key", "")

    def must_not_call(*args, **kwargs):
        raise AssertionError("키가 없으면 바깥에 묻지 않아야 합니다")

    monkeypatch.setattr(sun.httpx, "get", must_not_call)
    assert client.get("/coast/sun", params={"date": "2026-12-01"}).status_code == 503


def test_parse_rejects_strange_time():
    with pytest.raises(sun.SunUnavailable):
        sun.parse_kasi(OK_XML.replace("0724  ", "--"))


def test_place_detail_still_works_after_sun_path(client):
    assert client.get("/coast/3").json()["title"] == "성산일출봉"
