"""CORS 허용 규칙. 배포 미리보기 주소는 내 계정 것만 허용해야 합니다."""

import re

from main import LOCAL_ORIGINS, origin_regex

PREVIEW = r"^https://jeju-hanbakwi-[a-z0-9-]+-my-team\.vercel\.app$"


def allowed(regex: str, origin: str) -> bool:
    # Starlette 의 CORSMiddleware 와 같은 방식(fullmatch)으로 봅니다.
    return re.compile(regex).fullmatch(origin) is not None


def test_local_only_when_extra_is_empty():
    assert origin_regex("") == LOCAL_ORIGINS
    assert allowed(origin_regex(""), "http://localhost:3000")
    assert not allowed(origin_regex(""), "https://jeju-hanbakwi-abc123-my-team.vercel.app")


def test_preview_addresses_of_my_account_only():
    regex = origin_regex(PREVIEW)
    assert allowed(regex, "http://localhost:3000")  # 개발용은 그대로
    assert allowed(regex, "https://jeju-hanbakwi-8sd6bxbp9-my-team.vercel.app")  # 배포별 주소
    assert allowed(regex, "https://jeju-hanbakwi-web-git-my-jeju-my-team.vercel.app")  # 브랜치 주소
    assert not allowed(regex, "https://jeju-hanbakwi-abc-other-team.vercel.app")  # 다른 계정
    assert not allowed(regex, "https://evil.example/https://jeju-hanbakwi-a-my-team.vercel.app")


def test_cors_header_for_allowed_origin(client):
    # 앱 설정(ALLOWED_ORIGINS 기본값)의 주소에는 허용 머리글이 붙고, 모르는 주소에는 붙지 않습니다.
    ok = client.get("/health", headers={"Origin": "http://localhost:3000"})
    bad = client.get("/health", headers={"Origin": "https://evil.example"})
    assert ok.headers.get("access-control-allow-origin") == "http://localhost:3000"
    assert "access-control-allow-origin" not in bad.headers
