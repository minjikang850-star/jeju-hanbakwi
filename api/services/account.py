"""계정 삭제 (docs/api.md 의 DELETE /me).

스토어 정책 때문에 사용자가 앱 · 웹 안에서 직접 탈퇴할 수 있어야 합니다.
기록을 먼저 지우고 로그인 계정을 나중에 지웁니다.
=> 중간에 실패해도 로그인은 살아 있어서, 사용자가 다시 눌러 남은 것을 마저 지울 수 있습니다.
"""


class DeleteFailed(Exception):
    """DB 나 Supabase 로그인 서버에서 지우기가 실패함 → 502 delete_failed"""


def delete_account(repo, user_id: str) -> None:
    try:
        repo.delete_user_records(user_id)
        repo.delete_auth_user(user_id)
    except Exception as error:  # Supabase 쪽 오류는 종류가 많아 한데 묶어 알립니다
        raise DeleteFailed from error
