"""바당 도우미 사용 제한 (docs/api.md 의 POST /coast/chat "로그인 · 사용량").

- 무료: 계정마다 서버 키로 평생 FREE_LIMIT 번. 그 뒤엔 내 키(X-Gemini-Key)가 있어야 합니다.
- 속도 제한: 내 키로 써도 똑같이 1분 PER_MINUTE 번 · 하루(한국 날짜) PER_DAY 번.
  서버리스(Vercel)는 요청마다 다른 곳에서 돌 수 있어 메모리로는 셀 수 없어서, DB 기록(chat_usage)으로 셉니다.
- 성공한 답만 기록하므로, AI 가 답하지 못한 요청은 세지 않습니다.
"""

from datetime import datetime, time, timedelta, timezone

FREE_LIMIT = 3
PER_MINUTE = 5
PER_DAY = 30
KST = timezone(timedelta(hours=9))


class LimitReached(Exception):
    """제한에 걸림. 주소가 status 와 {code, message} 로 돌려줍니다."""

    def __init__(self, status: int, code: str, message: str, retry_after: int | None = None):
        super().__init__(message)
        self.status, self.code, self.message, self.retry_after = status, code, message, retry_after


def _iso(moment: datetime) -> str:
    return moment.astimezone(timezone.utc).isoformat()


def today_start(now: datetime) -> datetime:
    """한국 날짜의 오늘 0시. (서버는 세계 표준시로 돌아서 따로 구합니다)"""
    return datetime.combine(now.astimezone(KST).date(), time.min, tzinfo=KST)


def quota(repo, user_id: str, now: datetime | None = None) -> dict:
    """응답 모양(ChatQuota)."""
    now = now or datetime.now(timezone.utc)
    free_used = repo.count_chat_usage(user_id, key_source="server")
    return {
        "free_limit": FREE_LIMIT,
        "free_used": free_used,
        "free_left": max(FREE_LIMIT - free_used, 0),
        "per_minute": PER_MINUTE,
        "per_day": PER_DAY,
        "today_used": repo.count_chat_usage(user_id, since=_iso(today_start(now))),
    }


def check(repo, user_id: str, has_own_key: bool, now: datetime | None = None) -> str:
    """이번 요청을 해도 되는지 봅니다. 되면 쓸 키의 종류('server' | 'user'), 안 되면 LimitReached."""
    now = now or datetime.now(timezone.utc)
    if repo.count_chat_usage(user_id, since=_iso(now - timedelta(minutes=1))) >= PER_MINUTE:
        raise LimitReached(429, "rate_limit", f"너무 빨리 묻고 있어요. 1분에 {PER_MINUTE}번까지예요. 잠시 뒤 다시 물어봐 주세요.", 60)
    start = today_start(now)
    if repo.count_chat_usage(user_id, since=_iso(start)) >= PER_DAY:
        tomorrow = start + timedelta(days=1)
        raise LimitReached(429, "rate_limit", f"오늘은 {PER_DAY}번을 다 물었어요. 내일 다시 물어봐 주세요.", int((tomorrow - now).total_seconds()))
    if has_own_key:
        return "user"
    if repo.count_chat_usage(user_id, key_source="server") >= FREE_LIMIT:
        raise LimitReached(403, "free_limit", f"무료 {FREE_LIMIT}번을 다 썼어요. 내 Gemini 키를 넣으면 계속 쓸 수 있어요.")
    return "server"
