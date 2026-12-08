"""보안 점검(docs/security-check.md)에서 고친 것들 — 번호 범위 · DB 오류 503 · 운영 설정 · 속도 제한."""

import pytest
from postgrest.exceptions import APIError

import config
import main
from deps import get_key_checker
from main import LOCAL_ORIGINS, origin_regex
from services.rate_limit import RateLimiter, TooFast, client_ip
from services import road_route

OWN_KEY = "AIza" + "x" * 35  # 모양만 맞는 시험용 키


# ---- 번호 범위: DB 가 담을 수 없는 큰 수는 422 (예전엔 DB 오류로 500) ----


@pytest.mark.parametrize("path", ["/coast/9223372036854775808", "/coast/2147483648/info", "/coast/0"])
def test_out_of_range_place_id_is_422(client, path):
    assert client.get(path).status_code == 422


def test_out_of_range_ids_need_login_first_then_422(client, login):
    assert client.delete("/me/courses/9223372036854775808").status_code == 422
    assert client.put("/me/saved-places/2147483648").status_code == 422
    assert client.get("/me/courses?cursor=9223372036854775808").status_code == 422


def test_route_ids_longer_than_9_digits_are_422(client):
    assert client.get("/coast/route?ids=1,12345678901").status_code == 422


# ---- DB 오류는 503, 오류 내용은 밖으로 보내지 않음 ----


def test_db_error_becomes_503_without_details(client, repo, monkeypatch):
    def broken(*args, **kwargs):
        raise APIError({"message": "Forbidden", "code": "403", "details": "<html>비밀스러운 앞단 화면</html>"})

    monkeypatch.setattr(repo, "list_coast", broken)
    response = client.get("/coast?tag=노을")
    assert response.status_code == 503
    assert response.json() == {"detail": "자료를 지금 가져올 수 없습니다."}
    assert "html" not in response.text


# ---- 운영 설정: localhost CORS · /docs 는 운영에서 기본으로 끔 ----


def test_origin_regex_without_localhost():
    assert origin_regex("", allow_local=False) is None
    assert origin_regex("^https://a\\.example$", allow_local=False) == "^https://a\\.example$"
    assert origin_regex("", allow_local=True) == LOCAL_ORIGINS


@pytest.mark.parametrize(
    "deployed, value, dev_default, expected",
    [
        (False, "", True, True),    # 개발: 기본으로 켬
        (True, "", True, False),    # 운영: 기본으로 끔
        (True, "1", True, True),    # 운영이어도 SHOW_DOCS=1 이면 켬
        (False, "0", True, False),  # 개발이어도 0 이면 끔
    ],
)
def test_flag_is_off_by_default_when_deployed(monkeypatch, deployed, value, dev_default, expected):
    monkeypatch.setattr(config, "DEPLOYED", deployed)
    monkeypatch.setenv("SOME_FLAG", value)
    assert config._flag("SOME_FLAG", dev_default) is expected


# ---- 속도 제한 ----


def test_rate_limiter_counts_within_window():
    now = [0.0]
    limiter = RateLimiter(limit=2, per_seconds=60, clock=lambda: now[0])
    limiter.check("a")
    limiter.check("a")
    limiter.check("b")  # 다른 사람은 따로 셈
    with pytest.raises(TooFast) as slow:
        limiter.check("a")
    assert 1 <= slow.value.retry_after <= 61
    now[0] = 61  # 1분이 지나면 다시
    limiter.check("a")


def test_client_ip_uses_first_forwarded_address():
    assert client_ip({"x-forwarded-for": "1.2.3.4, 10.0.0.1"}, "testclient") == "1.2.3.4"
    assert client_ip({}, "testclient") == "testclient"


def test_key_check_is_limited_per_user(client, login):
    main.app.dependency_overrides[get_key_checker] = lambda: (lambda key: True)
    codes = [client.post("/coast/chat/key-check", headers={"X-Gemini-Key": OWN_KEY}).status_code for _ in range(6)]
    main.app.dependency_overrides.pop(get_key_checker, None)
    assert codes[:5] == [200] * 5
    assert codes[5] == 429


def test_route_is_limited_per_ip(client, monkeypatch):
    road_route.road_route.cache_clear()
    monkeypatch.setattr(road_route, "fetch_osrm", lambda points: (_ for _ in ()).throw(road_route.RouteUnavailable("꺼짐")))
    codes = [client.get("/coast/route?ids=1,2", headers={"x-forwarded-for": "5.6.7.8"}).status_code for _ in range(31)]
    road_route.road_route.cache_clear()
    assert 429 not in codes[:30]
    assert codes[30] == 429
    other = client.get("/coast/route?ids=1,2", headers={"x-forwarded-for": "9.9.9.9"})
    assert other.status_code != 429  # 다른 곳은 따로 셈
