// 커서 페이징 계산 (docs/api.md 의 "커서 페이징"). 화면 없이 테스트하려고 순수 함수로 둡니다.
// 서버는 { items, next_cursor } 를 돌려주고, next_cursor 가 null 이면 끝입니다.

export type Page<T> = { items: T[]; next_cursor: number | null };

/** "더 보기"로 받은 묶음을 뒤에 붙입니다. 같은 번호가 다시 와도 한 번만 남깁니다. */
export function appendPage<T>(list: T[], next: T[], keyOf: (item: T) => number): T[] {
  const seen = new Set(list.map(keyOf));
  return [...list, ...next.filter((item) => !seen.has(keyOf(item)))];
}

/** next_cursor 가 null 이 될 때까지 이어 받아 모두 모읍니다. (하트처럼 전부가 필요한 목록)
 *  maxCalls: 서버가 잘못돼 끝나지 않을 때를 막는 안전장치 */
export async function collectPages<T>(fetchPage: (cursor: number | null) => Promise<Page<T>>, maxCalls = 20): Promise<T[]> {
  const all: T[] = [];
  let cursor: number | null = null;
  for (let i = 0; i < maxCalls; i++) {
    const page: Page<T> = await fetchPage(cursor);
    all.push(...page.items);
    if (page.next_cursor === null || page.next_cursor === cursor) return all;
    cursor = page.next_cursor;
  }
  return all;
}

/** 주소 뒤에 붙일 ?cursor=&size= (값이 없는 칸은 빼고) */
export function pageQuery(params: Record<string, string | number | boolean | null | undefined>): string {
  const q = new URLSearchParams();
  for (const [key, value] of Object.entries(params)) {
    if (value === null || value === undefined || value === "") continue;
    q.set(key, String(value));
  }
  const text = q.toString();
  return text ? `?${text}` : "";
}
