"""서버의 시작점. 앱을 만들고, 주소 묶음(라우터)을 끼웁니다.

실행:  uvicorn main:app --reload        (api 폴더에서)
확인:  http://localhost:8000/docs       (주소를 직접 눌러 볼 수 있는 화면)

구조 (자세한 설명은 docs/architecture.md)
  routers/   주소 — 요청을 받아 넘기고 결과를 돌려주기만 합니다
  repo.py    DB — 다른 파일은 DB 를 직접 만지지 않고 여기 함수만 부릅니다
  deps.py    주소들이 함께 쓰는 "주입할 것"
"""

import logging

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from httpx import HTTPError
from postgrest.exceptions import APIError

from config import settings
from routers import account, admin, chat, coast, my_courses, saved_places, spots, system, consent

# 운영에서는 주소 설명 화면(/docs)을 끕니다 — 관리자 주소 목록까지 보여 주지 않게. (config.show_docs)
app = FastAPI(
    title="제주 한 바퀴 API",
    version="1.1.0",
    openapi_url="/openapi.json" if settings.show_docs else None,
)
log = logging.getLogger("api")

# 개발 중에는 localhost 의 어떤 포트든 허용 (Flutter 웹은 실행할 때마다 포트가 바뀝니다)
LOCAL_ORIGINS = r"http://(localhost|127\.0\.0\.1)(:\d+)?"


def origin_regex(extra: str, allow_local: bool = True) -> str | None:
    """localhost 허용 규칙(개발에서만)에 .env 의 ALLOWED_ORIGIN_REGEX(배포 미리보기 주소 등)를 더합니다."""
    parts = ([LOCAL_ORIGINS] if allow_local else []) + ([extra] if extra else [])
    if not parts:
        return None
    return parts[0] if len(parts) == 1 else "|".join(f"(?:{p})" for p in parts)


# 다른 주소의 화면(웹·앱)이 이 서버를 부를 수 있게 허락합니다.
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.allowed_origins,
    allow_origin_regex=origin_regex(settings.allowed_origin_regex, settings.allow_localhost),
    allow_methods=["*"],
    allow_headers=["*"],
)


# DB(Supabase)가 오류로 답하거나 닿지 않으면 500 대신 503 으로. 오류 내용은 화면에 보내지 않고 로그에만 남깁니다.
@app.exception_handler(APIError)
@app.exception_handler(HTTPError)
async def data_unavailable(_request: Request, error: Exception):
    log.warning("DB 응답 오류: %s", type(error).__name__)
    return JSONResponse(status_code=503, content={"detail": "자료를 지금 가져올 수 없습니다."})


# 주소 묶음을 끼웁니다. 새 주소 묶음을 만들면 여기에 한 줄 더합니다.
app.include_router(system.router)   # /health
app.include_router(spots.router)    # /meta, /spots
app.include_router(coast.router)    # /coast/meta, /coast (내 주제: 해안·포구)
app.include_router(chat.router)     # POST /coast/chat (바당 도우미 챗봇)
app.include_router(my_courses.router)  # /me/courses (나만의 바당길 저장, 로그인 필요)
app.include_router(saved_places.router)  # /me/saved-places (찜한 곳, 로그인 필요)
app.include_router(consent.router)  # /me/consent (개인정보 동의 기록, 로그인 필요)
app.include_router(account.router)  # DELETE /me (계정 삭제, 로그인 필요)
app.include_router(admin.router)    # /admin/places (관리자: 해안·포구 관리, ADMIN_EMAILS)
