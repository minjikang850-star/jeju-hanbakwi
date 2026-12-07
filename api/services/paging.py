"""커서 페이징에서 되풀이되는 계산 한 가지. (강사 main 의 services/paging.py 와 같은 방식)

목록 주소는 모두 같은 방법으로 "다음 묶음이 더 있는지"를 압니다.
  1) size 보다 하나 더(size + 1개) 가져온다.
  2) 하나 더 왔으면 뒤에 더 있다는 뜻이다. 그 하나는 버리고, 남은 것의 마지막 번호를 next_cursor 로 준다.
  3) 하나 더 오지 않았으면 끝이다. next_cursor 는 None.
쪽 번호(offset) 대신 "마지막으로 본 번호"를 쓰므로, 그 사이에 줄이 더해지거나 빠져도 겹치거나 건너뛰지 않습니다.
전체 개수를 세지 않아도 "더 보기" 단추를 보일지 알 수 있습니다.
"""

PAGE_SIZE = 20       # size 를 안 주면
MAX_PAGE_SIZE = 50   # 한 번에 너무 많이 가져가지 않게


def cut_page(rows: list, size: int, cursor_of=lambda row: row["id"]):
    """rows(최대 size + 1개)를 → (이번 묶음, next_cursor) 로 나눕니다.

    cursor_of: 한 줄에서 커서로 쓸 번호를 꺼내는 함수. (기본은 id)
    """
    if len(rows) <= size:
        return rows, None
    page = rows[:size]
    return page, cursor_of(page[-1])
