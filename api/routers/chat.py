"""바당 도우미 챗봇 주소 (docs/api.md 의 POST /coast/chat). 받아서 services/chat.py 에 넘기기만 합니다."""

from fastapi import APIRouter, Depends, HTTPException

from deps import get_chat_ask
from repo import get_repo
from schemas import ChatReply, ChatRequest
from services.chat import ChatUnavailable, answer

router = APIRouter(prefix="/coast", tags=["해안·포구"])


@router.post("/chat", response_model=ChatReply)
def chat(request: ChatRequest, repo=Depends(get_repo), ask=Depends(get_chat_ask)):
    history = [turn.model_dump() for turn in request.history]
    try:
        return answer(repo, request.message, history, ask=ask)
    except ChatUnavailable as error:
        raise HTTPException(status_code=503, detail="바당 도우미가 지금 답할 수 없어요.") from error
