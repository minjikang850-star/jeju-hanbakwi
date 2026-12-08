"""환경변수(.env)를 한 곳에서 읽습니다.

비밀 값은 코드에 적지 않고 api/.env 파일에 둡니다. (.env 는 git 에 올라가지 않습니다)
처음에는 .env.example 을 .env 로 복사해서 값을 채우세요.
"""

import os
from pathlib import Path

from dotenv import load_dotenv

# 어디서 실행하든 api/.env 를 읽도록 이 파일 위치를 기준으로 찾습니다.
load_dotenv(Path(__file__).parent / ".env")


def _env(name: str, default: str = "") -> str:
    return os.getenv(name, default).strip()


# Vercel 은 배포한 서버에 VERCEL=1 을 넣어 줍니다. 운영인지 개발인지 따로 적지 않아도 알 수 있습니다.
DEPLOYED = bool(os.getenv("VERCEL"))


def _flag(name: str, dev_default: bool) -> bool:
    """켜기/끄기 값. 비어 있으면 개발에서는 dev_default, 운영에서는 끔(안전한 쪽)."""
    value = _env(name)
    if not value:
        return dev_default and not DEPLOYED
    return value.lower() in ("1", "true", "yes")


class Settings:
    # Supabase (DB)
    supabase_url = _env("SUPABASE_URL").rstrip("/")
    supabase_service_role_key = _env("SUPABASE_SERVICE_ROLE_KEY")

    # 이 서버를 불러도 되는 화면 주소들(쉼표로 구분). 배포한 웹·앱 주소를 여기에 추가합니다.
    allowed_origins = [o.strip() for o in _env("ALLOWED_ORIGINS", "http://localhost:3000").split(",") if o.strip()]

    # 배포할 때마다 바뀌는 화면 주소(Vercel 미리보기·배포별 주소)를 허용하는 정규식. 비우면 쓰지 않습니다.
    # 예: ^https://jeju-hanbakwi-[a-z0-9-]+-내계정\.vercel\.app$  (내 계정 주소만 맞도록 끝을 계정 이름으로 고정)
    allowed_origin_regex = _env("ALLOWED_ORIGIN_REGEX")

    # localhost 의 아무 포트나 허용할지. 개발 편의용이라 운영에서는 기본으로 끕니다. (켜려면 ALLOW_LOCALHOST=1)
    allow_localhost = _flag("ALLOW_LOCALHOST", dev_default=True)

    # /docs · /openapi.json (주소 설명 화면). 운영에서는 관리자 주소 목록까지 보이므로 기본으로 끕니다. (켜려면 SHOW_DOCS=1)
    show_docs = _flag("SHOW_DOCS", dev_default=True)

    # 한국천문연구원 출몰시각(공공데이터포털) 인증키 — 비밀 값. Decoding 인증키를 넣습니다.
    kasi_api_key = _env("KASI_API_KEY")

    # 바당 도우미 챗봇(POST /coast/chat) — Google AI Studio 에서 받은 Gemini 키. 비밀 값.
    gemini_api_key = _env("GEMINI_API_KEY")
    gemini_model = _env("GEMINI_MODEL", "gemini-3.8-flash")
    # 기본 모델이 붐빌 때(503·429) 한 번 넘어가 묻는 가벼운 모델. 비우면 넘어가지 않습니다.
    gemini_fallback_model = _env("GEMINI_FALLBACK_MODEL", "gemini-3.5-flash-lite")

    # 도로 경로(길찾기) 서버. 비밀 값이 아니라서 기본값을 둡니다. (공개 시험 서버 — 학습용)
    osrm_url = _env("OSRM_URL", "https://router.project-osrm.org").rstrip("/")

    # 관리자 이메일(쉼표로 구분). 이 이메일로 구글 로그인한 사람만 /admin 주소를 씁니다.
    # 비밀 값은 아니지만 서버에만 둡니다 — 화면이 "나는 관리자"라고 우겨도 서버가 판단하게.
    admin_emails = [e.strip().lower() for e in _env("ADMIN_EMAILS").split(",") if e.strip()]


settings = Settings()
