import { describe, expect, it } from "vitest";
import { appendPage, collectPages, pageQuery, type Page } from "./paging";

describe("커서 페이징 (docs/api.md)", () => {
  it("더 보기로 받은 묶음을 뒤에 붙이고 같은 번호는 한 번만 둔다", () => {
    const list = [{ id: 1 }, { id: 2 }];
    expect(appendPage(list, [{ id: 2 }, { id: 3 }], (x) => x.id)).toEqual([{ id: 1 }, { id: 2 }, { id: 3 }]);
  });

  it("next_cursor 가 null 이 될 때까지 이어 받는다", async () => {
    const pages: Record<string, Page<number>> = {
      null: { items: [5, 4], next_cursor: 4 },
      4: { items: [3, 2], next_cursor: 2 },
      2: { items: [1], next_cursor: null },
    };
    const asked: (number | null)[] = [];
    const all = await collectPages(async (cursor) => {
      asked.push(cursor);
      return pages[String(cursor)];
    });
    expect(all).toEqual([5, 4, 3, 2, 1]);
    expect(asked).toEqual([null, 4, 2]);
  });

  it("서버가 같은 커서를 계속 주어도 끝없이 묻지 않는다", async () => {
    let calls = 0;
    await collectPages(async () => {
      calls += 1;
      return { items: [1], next_cursor: 7 };
    });
    expect(calls).toBe(2); // 같은 커서가 다시 오면 멈춤
    let calls2 = 0;
    await collectPages(async (c) => ({ items: [], next_cursor: (calls2 += 1) + (c ?? 0) }), 3);
    expect(calls2).toBe(3); // 안전장치 maxCalls
  });

  it("빈 값은 주소에 넣지 않는다", () => {
    expect(pageQuery({ q: "함덕 해변", area: "", cursor: null, size: 20, hidden: false })).toBe("?q=%ED%95%A8%EB%8D%95+%ED%95%B4%EB%B3%80&size=20&hidden=false");
    expect(pageQuery({ cursor: null })).toBe("");
  });
});
