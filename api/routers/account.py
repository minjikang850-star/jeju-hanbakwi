"""계정 삭제 주소 (docs/api.md 의 DELETE /me).

받아서 services/account.py 에 넘기기만 합니다.
지우는 사람은 서버가 토큰으로 확인한 user.id 뿐입니다. (본문 · 주소로 ID 를 받지 않음)
"""

from fastapi import APIRouter, Depends, HTTPException, Response

from auth import get_current_user
from repo import get_repo
from schemas import User
from services.account import DeleteFailed, delete_account

router = APIRouter(prefix="/me", tags=["계정"])


@router.delete("", status_code=204)
def delete_me(user: User = Depends(get_current_user), repo=Depends(get_repo)):
    try:
        delete_account(repo, user.id)
    except DeleteFailed as error:
        detail = {"code": "delete_failed", "message": "계정을 지우지 못했어요. 잠시 뒤 다시 시도해 주세요."}
        raise HTTPException(status_code=502, detail=detail) from error
    return Response(status_code=204)
