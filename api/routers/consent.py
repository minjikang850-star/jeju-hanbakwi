"""개인정보 동의 주소 (docs/api.md 의 GET · PUT /me/consent).

받아서 services/consent.py 에 넘기고 돌려주기만 합니다.
로그인한 사람만 — 사용자 ID 는 서버가 토큰으로 확인한 user.id 만 씁니다.
"""

from fastapi import APIRouter, Depends, HTTPException

from auth import get_current_user
from repo import get_repo
from schemas import ConsentRequest, ConsentState, User
from services.consent import OldVersion, agree, consent_state

router = APIRouter(prefix="/me/consent", tags=["개인정보 동의"])


@router.get("", response_model=ConsentState)
def get_consent(user: User = Depends(get_current_user), repo=Depends(get_repo)):
    return consent_state(repo, user.id)


@router.put("", response_model=ConsentState)
def put_consent(body: ConsentRequest, user: User = Depends(get_current_user), repo=Depends(get_repo)):
    try:
        return agree(repo, user.id, body.version)
    except OldVersion as error:
        detail = {"code": "old_version", "message": "동의서가 바뀌었어요. 새 동의서를 읽고 다시 동의해 주세요."}
        raise HTTPException(status_code=400, detail=detail) from error
