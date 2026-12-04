import { describe, expect, it } from "vitest";
import sample from "./coast-sample.json";
import { HAENYEO_PLACES, storyLineFor } from "./story";
import { safetyFor } from "./official";
import { filterCoast, fromApiCoast, type ApiCoastPlace } from "./coast";
import { COAST_TEXT, OFFICIAL_LINKS, SAFETY_TEXT, STORY_TEXT } from "./brand";

const titles = new Set((sample as { title: string }[]).map((p) => p.title));
const byTitle = (t: string) => (sample as { title: string; tags: string[]; kind: string }[]).find((p) => p.title === t)!;

describe("이야기 한 꼭지: 제주 해녀 (트윈쉽스 참고자료 3.6)", () => {
  it("이어지는 장소는 모두 바당올레 장소 목록 안에 있다 (지어낸 장소 없음)", () => {
    for (const p of HAENYEO_PLACES) expect(titles.has(p.title), p.title).toBe(true);
  });
  it("참고자료의 사실(2016 유네스코 · 불턱)과 지킬 것(촬영 동의 · 보기만)이 들어 있다", () => {
    const text = [...STORY_TEXT.body, ...STORY_TEXT.rules].join(" ");
    expect(text).toContain("2016년 유네스코 인류무형문화유산");
    expect(text).toContain("불턱");
    expect(text).toContain("동의");
    expect(text).toContain("보기만");
  });
  it("메인 테마는 8개(4개씩 2줄): 참고자료 7개 분류 + 일출·일몰, 테마마다 장소가 있다", () => {
    expect(COAST_TEXT.themes.map((t) => t.tag)).toEqual(["배·물 체험", "물가 체험", "해녀", "지질·풍경", "일출·일몰", "이야기", "생태", "먹거리·포구"]);
    const places = (sample as unknown as ApiCoastPlace[]).map(fromApiCoast);
    for (const t of COAST_TEXT.themes) expect(filterCoast(places, { area: null, tag: t.tag, query: "" }).length, t.tag).toBeGreaterThan(0);
  });
  it("메인 테마 #해녀 를 고르면 해녀와 이어진 곳이 모두 나온다", () => {
    expect(COAST_TEXT.themes.map((t) => t.tag)).toContain("해녀");
    const places = (sample as unknown as ApiCoastPlace[]).map(fromApiCoast);
    const shown = filterCoast(places, { area: null, tag: "해녀", query: "" }).map((p) => p.title);
    expect(new Set(shown)).toEqual(new Set(HAENYEO_PLACES.map((p) => p.title)));
  });
  it("장소 한 줄: 해녀와 이어진 곳만", () => {
    expect(storyLineFor("법환포구")).toContain("해녀");
    expect(storyLineFor("협재해수욕장")).toBeNull();
  });
});

describe("안전 문구 (참고자료 3.7)", () => {
  it("배 타는 곳은 결항·물가, 바닷가는 물가, 맛집은 없음", () => {
    expect(safetyFor(byTitle("성산항"))).toEqual(["결항", "물가"]);
    expect(safetyFor(byTitle("협재해수욕장"))).toEqual(["물가"]);
    expect(safetyFor(byTitle("동문재래시장"))).toEqual([]);
  });
  it("문구는 참고자료와 같고, 공식 링크가 붙는다", () => {
    expect(SAFETY_TEXT.결항.body).toContain("신분증");
    expect(SAFETY_TEXT.물가.body).toContain("구명조끼");
    expect(SAFETY_TEXT.물가.body).toContain("119");
    for (const s of Object.values(SAFETY_TEXT)) expect(s.link.url.startsWith("https://")).toBe(true);
  });
  it("모든 화면 아래 공식 링크: 운항 · 바다 날씨 · 비짓제주 · 일출일몰", () => {
    const urls = OFFICIAL_LINKS.items.map((l) => l.url).join(" ");
    for (const host of ["komsa.or.kr", "weather.go.kr", "visitjeju.net", "astro.kasi.re.kr"]) expect(urls).toContain(host);
  });
});
