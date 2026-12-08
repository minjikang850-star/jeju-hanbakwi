"""개인정보 수집·이용 동의 기록 (docs/api.md 의 GET · PUT /me/consent, 내용은 docs/privacy.md).

- 화면이 동의를 받은 뒤 "누가 · 언제 · 어느 버전에" 동의했는지 서버에 남깁니다. (나중에 확인할 수 있게)
- 동의서 글을 바꾸면 CONSENT_VERSION 을 올리고, 웹 brand.ts · 앱 brand.dart 의 버전도 같은 값으로 바꿉니다.
  그러면 예전에 동의한 사람에게도 화면이 동의 창을 다시 보여 줍니다.
"""

CONSENT_VERSION = "2026-12-04"


class OldVersion(Exception):
    """지금 버전이 아닌 동의서에 동의함 → 400 old_version"""


def consent_state(repo, user_id: str) -> dict:
    mine = repo.get_consent(user_id)
    return {"current": CONSENT_VERSION, "version": mine["version"] if mine else None, "agreed_at": mine["agreed_at"] if mine else None}


def agree(repo, user_id: str, version: str) -> dict:
    if version != CONSENT_VERSION:
        raise OldVersion
    mine = repo.get_consent(user_id)
    if mine is None or mine["version"] != version:  # 같은 버전에 또 동의하면 새로 쌓지 않음
        repo.add_consent(user_id, version)
    return consent_state(repo, user_id)
