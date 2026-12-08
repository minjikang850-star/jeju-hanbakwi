"""간단한 속도 제한 — "같은 사람(또는 같은 곳)이 정한 시간 안에 몇 번까지".

DB 를 쓰지 않고 서버 메모리에서 셉니다. 그래서 Vercel 처럼 서버가 여러 대 뜨면 대마다 따로 세는
느슨한 제한이지만, 한 곳에서 쉬지 않고 두드리는 것은 막을 수 있습니다.
(바당 도우미 답처럼 꼭 정확해야 하는 제한은 DB 로 세는 services/chat_limits.py 를 씁니다)
"""

import time
from collections import deque


class TooFast(Exception):
    def __init__(self, retry_after: int):
        super().__init__("too fast")
        self.retry_after = retry_after


class RateLimiter:
    def __init__(self, limit: int, per_seconds: int, clock=time.monotonic):
        self.limit, self.per, self.clock = limit, per_seconds, clock
        self.hits: dict[str, deque] = {}

    def check(self, key: str) -> None:
        """한 번 셉니다. 정한 수를 넘으면 TooFast(몇 초 뒤 다시)."""
        now = self.clock()
        q = self.hits.setdefault(key, deque())
        while q and now - q[0] >= self.per:
            q.popleft()
        if len(q) >= self.limit:
            raise TooFast(max(int(self.per - (now - q[0])) + 1, 1))
        q.append(now)
        if len(self.hits) > 10_000:  # 오래 켜 둔 서버의 메모리가 계속 늘지 않게, 빈 칸은 정리
            for k in [k for k, v in self.hits.items() if not v or now - v[-1] >= self.per]:
                del self.hits[k]


# 키 확인: 한 사람 1분 5번 (남의 키를 계속 대어 보는 것을 막음)
key_check_limit = RateLimiter(limit=5, per_seconds=60)
# 길찾기: 같은 곳(IP) 1분 30번 (공개 시험 길찾기 서버를 아낌)
route_limit = RateLimiter(limit=30, per_seconds=60)


def client_ip(headers, fallback: str | None) -> str:
    """Vercel 은 원래 접속한 곳을 x-forwarded-for 의 맨 앞에 적어 줍니다."""
    forwarded = headers.get("x-forwarded-for", "")
    return forwarded.split(",")[0].strip() or fallback or "unknown"
