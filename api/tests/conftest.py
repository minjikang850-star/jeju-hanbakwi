import sys
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

# api 폴더를 import 경로에 넣어 `import main` 이 되게 합니다.
sys.path.insert(0, str(Path(__file__).parent.parent))

import main  # noqa: E402
from config import settings  # noqa: E402
from repo import get_repo  # noqa: E402
from tests.fakes import FakeRepo  # noqa: E402


@pytest.fixture(autouse=True)
def no_real_keys(monkeypatch):
    """테스트는 진짜 Supabase 를 부르지 않습니다. (PC 에 키가 있어도 비웁니다)"""
    monkeypatch.setattr(settings, "supabase_url", "")
    monkeypatch.setattr(settings, "supabase_service_role_key", "")
    monkeypatch.setattr(settings, "gemini_api_key", "")  # 진짜 Gemini 도 부르지 않습니다


@pytest.fixture(autouse=True)
def fresh_rate_limits():
    """속도 제한 기록은 서버 메모리에 남으므로, 테스트끼리 섞이지 않게 비웁니다."""
    from services import rate_limit

    rate_limit.key_check_limit.hits.clear()
    rate_limit.route_limit.hits.clear()


@pytest.fixture
def repo():
    return FakeRepo()


@pytest.fixture
def client(repo):
    main.app.dependency_overrides[get_repo] = lambda: repo
    yield TestClient(main.app)
    main.app.dependency_overrides.clear()


TEST_USER_ID = "00000000-0000-0000-0000-000000000001"


@pytest.fixture
def login():
    """로그인한 것으로 (토큰 확인을 건너뛰고 이 사용자로). 로그아웃은 테스트가 끝나면 저절로."""
    from auth import get_current_user
    from schemas import User

    main.app.dependency_overrides[get_current_user] = lambda: User(id=TEST_USER_ID, email="tester@example.com")
    yield TEST_USER_ID
    main.app.dependency_overrides.pop(get_current_user, None)
