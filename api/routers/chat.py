"""바당 도우미 챗봇 주소 (docs/api.md 의 POST /coast/chat · GET /coast/chat/quota · POST /coast/chat/key-check).

받아서 services 에 넘기고 돌려주기만 합니다.
- 로그인한 사람만 (user.id 는 서버가 토큰으로 확인한 값)
- 제한(무료 3번 · 속도)은 services/chat_limits.py, 답은 services/chat.py
- X-Gemini-Key: 사용자 자기 키. 이 요청에만 쓰고 저장 · 기록하지 않습니다.
"""

import logging
from typing import Annotated

from fastapi import APIRouter, Depends, Header, HTTPException

from auth import get_current_user
from deps import get_chat_ask, get_key_checker
from repo import get_repo
from schemas import ChatQuota, ChatReply, ChatRequest, KeyCheck, User
from services import chat_limits
from services.rate_limit import TooFast, key_check_limit
from services.chat import BadKey, ChatUnavailable, answer

router = APIRouter(prefix="/coast", tags=["해안·포구"])
log = logging.getLogger("chat")

# 키의 모양만 봅니다(영문 · 숫자 · _ · - · . 20~200자). 맞는 키인지는 Gemini 가 판단합니다.
KEY_PATTERN = r"^[A-Za-z0-9_.\-]{20,200}$"
UserKey = Annotated[str | None, Header(alias="X-Gemini-Key", pattern=KEY_PATTERN)]
RequiredUserKey = Annotated[str, Header(alias="X-Gemini-Key", pattern=KEY_PATTERN)]


def fail(status: int, code: str, message: str, retry_after: int | None = None) -> HTTPException:
    headers = {"Retry-After": str(retry_after)} if retry_after else None
    return HTTPException(status_code=status, detail={"code": code, "message": message}, headers=headers)


def usage_unavailable(error: Exception) -> HTTPException:
    log.warning("바당 도우미 사용 기록을 읽지 못함: %s", type(error).__name__)
    return fail(503, "usage_unavailable", "사용 기록을 확인하지 못했어요. DB 에 004_chat_usage.sql 을 실행했는지 확인해 주세요.")


@router.post("/chat", response_model=ChatReply)
def chat(
    request: ChatRequest,
    user_key: UserKey = None,
    user: User = Depends(get_current_user),
    repo=Depends(get_repo),
    ask=Depends(get_chat_ask),
):
    try:
        key_source = chat_limits.check(repo, user.id, has_own_key=bool(user_key))
    except chat_limits.LimitReached as limit:
        raise fail(limit.status, limit.code, limit.message, limit.retry_after) from None
    except Exception as error:  # 표가 없음 등 — 셀 수 없으면 서버 키를 쓰지 않음
        raise usage_unavailable(error) from None

    history = [turn.model_dump() for turn in request.history]
    try:
        reply = answer(repo, request.message, history, ask=ask, api_key=user_key)
    except BadKey:
        raise fail(400, "bad_key", "넣은 Gemini 키를 쓸 수 없어요. 키를 다시 확인해 주세요.") from None
    except ChatUnavailable:
        raise fail(503, "ai_unavailable", "바당 도우미가 지금 답할 수 없어요.") from None

    try:
        repo.add_chat_usage(user.id, key_source)
    except Exception as error:  # 답은 이미 만들었으니 돌려줌 (기록 실패는 로그로)
        log.warning("바당 도우미 사용 기록 실패(답은 그대로 돌려줍니다): %s", type(error).__name__)
    return reply


@router.get("/chat/quota", response_model=ChatQuota)
def chat_quota(user: User = Depends(get_current_user), repo=Depends(get_repo)):
    try:
        return chat_limits.quota(repo, user.id)
    except Exception as error:
        raise usage_unavailable(error) from None


@router.post("/chat/key-check", response_model=KeyCheck)
def key_check(user_key: RequiredUserKey, user: User = Depends(get_current_user), check=Depends(get_key_checker)):
    """설정의 "확인" 단추. 키가 쓸 수 있는 키인지만 알려 주고, 키는 저장하지 않습니다."""
    try:
        key_check_limit.check(user.id)
    except TooFast as slow:
        raise fail(429, "rate_limit", "잠시 뒤 다시 확인해 주세요.", slow.retry_after) from None
    try:
        ok = check(user_key)
    except ChatUnavailable:
        return {"ok": False, "message": "AI 서비스에 닿지 못했어요. 잠시 뒤 다시 확인해 주세요."}
    if ok:
        return {"ok": True, "message": "쓸 수 있는 키예요."}
    return {"ok": False, "message": "쓸 수 없는 키예요. 키를 다시 확인해 주세요."}
