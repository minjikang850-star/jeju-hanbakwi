"""여러 주소가 함께 쓰는 값 검사.

번호 칸에 아주 큰 수(예: 9223372036854775808)가 오면 DB 가 오류를 내서 500 이 나갔습니다.
DB 번호 칸(int)이 담을 수 있는 범위만 받아, 벗어나면 FastAPI 가 422 로 돌려보내게 합니다.
"""

from typing import Annotated

from fastapi import Path

MAX_ROW_ID = 2_147_483_647  # Postgres int 의 가장 큰 값

RowId = Annotated[int, Path(ge=1, le=MAX_ROW_ID, description="번호 (1 ~ 2147483647)")]
