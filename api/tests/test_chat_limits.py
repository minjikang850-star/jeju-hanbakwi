"""바당 도우미 로그인 · 무료 3번 · 내 키 · 속도 제한 (docs/api.md 의 POST /coast/chat "로그인 · 사용량")."""

from datetime import datetime, timedelta, timezone

import pytest

import main
from deps import get_chat_ask, get_key_checker
from services import chat as chat_service
from services import chat_limits
from tests.conftest import TEST_USER_ID

OWN_KEY = "AIza" + "x" * 35  # 모양만 맞는 시험용 키
OTHER_USER = "00000000-0000-0000-0000-000000000002"
NOW = datetime(2026, 12, 3, 5, 0, tzinfo=timezone.utc)  # 한국 14:00
ANSWER = '{"reply": "함덕해수욕장을 추천해요.", "place_ids": [1]}'


class FakeAi:
    """정해 둔 답을 돌려주고, 받은 키를 기억합니다. bad_key · down 이면 오류를 흉내 냅니다."""

    def __init__(self, bad_key=False, down=False):
        self.keys, self.bad_key, self.down = [], bad_key, down

    def __call__(self, system, history, message, tools, api_key=None):
        self.keys.append(api_key)
        if self.down:
            raise chat_service.ChatUnavailable("시험용 고장")
        if self.bad_key and api_key:
            raise chat_service.BadKey("시험용")
        return ANSWER


@pytest.fixture
def ai():
    fake = FakeAi()
    main.app.dependency_overrides[get_chat_ask] = lambda: fake
    yield fake
    main.app.dependency_overrides.pop(get_chat_ask, None)


def use_ai(fake):
    main.app.dependency_overrides[get_chat_ask] = lambda: fake


def ask(client, key=None):
    headers = {"X-Gemini-Key": key} if key else {}
    return client.post("/coast/chat", json={"message": "해변 알려줘"}, headers=headers)


def old_server_uses(repo, user_id, n):
    """열흘 전에 서버 키로 n 번 (속도 제한에는 걸리지 않고 무료 횟수만 줄어든 상태)"""
    for _ in range(n):
        repo.add_chat_usage(user_id, "server", created_at=datetime.now(timezone.utc) - timedelta(days=10))


# ---- 로그인 ----


@pytest.mark.parametrize("path", ["/coast/chat", "/coast/chat/key-check"])
def test_login_required_post(client, ai, path):
    response = client.post(path, json={"message": "안녕"}, headers={"X-Gemini-Key": OWN_KEY})
    assert response.status_code == 401
    assert ai.keys == [], "로그인하지 않으면 AI 를 부르지 않음"


def test_login_required_quota(client):
    assert client.get("/coast/chat/quota").status_code == 401


def test_bad_token_is_401(client, ai):
    """진짜 문지기: 토큰이 틀리면 401 (테스트는 Supabase 설정을 비워 두어 확인할 곳이 없음)"""
    response = client.post("/coast/chat", json={"message": "안녕"}, headers={"Authorization": "Bearer fake-token"})
    assert response.status_code == 401


# ---- 무료 3번 ----


def test_three_free_answers_then_403(client, ai, login, repo):
    for i in range(3):
        assert ask(client).status_code == 200, f"{i + 1}번째"
    response = ask(client)
    assert response.status_code == 403
    assert response.json()["detail"]["code"] == "free_limit"
    assert ai.keys == [None, None, None], "무료는 서버 키로 (사용자 키 없음)"
    assert [r["key_source"] for r in repo.chat_usage] == ["server"] * 3


def test_free_count_is_per_account(client, ai, login, repo):
    old_server_uses(repo, OTHER_USER, 3)  # 다른 사람이 다 쓴 것은 상관없음
    assert ask(client).status_code == 200


def test_own_key_after_free_limit(client, ai, login, repo):
    old_server_uses(repo, login, 3)
    response = ask(client, OWN_KEY)
    assert response.status_code == 200
    assert ai.keys == [OWN_KEY], "내 키로 물음"
    assert repo.chat_usage[-1]["key_source"] == "user"
    assert client.get("/coast/chat/quota").json()["free_left"] == 0


def test_own_key_does_not_use_free(client, ai, login):
    ask(client, OWN_KEY)
    assert client.get("/coast/chat/quota").json()["free_used"] == 0


def test_failed_answer_is_not_counted(client, login, repo):
    use_ai(FakeAi(down=True))
    assert ask(client).status_code == 503
    assert repo.chat_usage == []
    main.app.dependency_overrides.pop(get_chat_ask, None)


def test_bad_own_key_is_400(client, login, repo):
    use_ai(FakeAi(bad_key=True))
    response = ask(client, OWN_KEY)
    main.app.dependency_overrides.pop(get_chat_ask, None)
    assert response.status_code == 400
    assert response.json()["detail"]["code"] == "bad_key"
    assert OWN_KEY not in response.text, "응답에 키를 되돌려 보내지 않음"
    assert repo.chat_usage == []


@pytest.mark.parametrize("key", ["shortkey", "a b c d e f g h i j k l m n", "x" * 201])
def test_key_shape_is_checked(client, ai, login, key):
    response = client.post("/coast/chat", json={"message": "안녕"}, headers={"X-Gemini-Key": key})
    assert response.status_code == 422
    assert ai.keys == []


# ---- 속도 제한 ----


def test_rate_limit_per_minute_even_with_own_key(client, ai, login, repo):
    for _ in range(5):
        repo.add_chat_usage(login, "user", created_at=datetime.now(timezone.utc) - timedelta(seconds=20))
    response = ask(client, OWN_KEY)
    assert response.status_code == 429
    assert response.json()["detail"]["code"] == "rate_limit"
    assert response.headers["Retry-After"] == "60"
    assert ai.keys == [], "내 키여도 막음"


class TimesRepo:
    """기록 시각 목록만 들고 count_chat_usage 를 흉내 냅니다."""

    def __init__(self, times):
        self.times = times

    def count_chat_usage(self, user_id, since=None, key_source=None):
        start = datetime.fromisoformat(since) if since else None
        return sum(1 for t in self.times if start is None or t >= start)


def test_rate_limit_per_day_in_korea_date():
    with pytest.raises(chat_limits.LimitReached) as caught:
        chat_limits.check(TimesRepo([NOW - timedelta(hours=1)] * 30), TEST_USER_ID, has_own_key=True, now=NOW)
    assert caught.value.status == 429
    assert caught.value.retry_after == 10 * 3600, "한국 자정(=10시간 뒤)까지"


def test_yesterday_in_korea_is_not_today():
    """한국 12/2 23:30 (= UTC 12/2 14:30) 30번은 12/3 의 하루 30번에 넣지 않음"""
    yesterday = [datetime(2026, 12, 2, 14, 30, tzinfo=timezone.utc)] * 30
    assert chat_limits.check(TimesRepo(yesterday), TEST_USER_ID, has_own_key=True, now=NOW) == "user"


def test_quota_numbers(client, login, repo):
    old_server_uses(repo, login, 1)
    repo.add_chat_usage(login, "user")
    assert client.get("/coast/chat/quota").json() == {
        "free_limit": 3, "free_used": 1, "free_left": 2, "per_minute": 5, "per_day": 30, "today_used": 1,
    }


def test_usage_table_missing_is_503_not_free(client, ai, login, repo):
    """사용 기록을 셀 수 없으면 서버 키로 답하지 않음 (무료 횟수를 넘길 수 있어서)"""
    def broken(*args, **kwargs):
        raise RuntimeError("relation chat_usage does not exist")

    repo.count_chat_usage = broken
    response = ask(client)
    assert response.status_code == 503
    assert response.json()["detail"]["code"] == "usage_unavailable"
    assert ai.keys == []


# ---- 키 확인 ----


@pytest.mark.parametrize("result, ok", [(True, True), (False, False), (chat_service.ChatUnavailable("닿지 못함"), False)])
def test_key_check(client, login, result, ok):
    def check(key):
        if isinstance(result, Exception):
            raise result
        return result

    main.app.dependency_overrides[get_key_checker] = lambda: check
    body = client.post("/coast/chat/key-check", headers={"X-Gemini-Key": OWN_KEY}).json()
    main.app.dependency_overrides.pop(get_key_checker, None)
    assert body["ok"] is ok and body["message"]
    assert OWN_KEY not in str(body)


def test_bad_key_error_detection():
    class E(Exception):
        def __init__(self, code, text):
            super().__init__(text)
            self.code = code

    assert chat_service.is_bad_key(E(400, "API key not valid. Please pass a valid API key."))
    assert chat_service.is_bad_key(E(403, "permission denied"))
    assert not chat_service.is_bad_key(E(400, "Invalid function name"))
    assert not chat_service.is_bad_key(E(503, "high demand"))
