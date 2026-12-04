import { describe, expect, it } from "vitest";
import { loadCoastPlaces } from "./coast";
import { GUIDED_TITLES, guideFor } from "./official";

const places = loadCoastPlaces();
const byTitle = (title: string) => places.find((p) => p.title === title)!;

describe("guideFor (공식 안내·주의)", () => {
  it("표의 이름은 모두 실제 데이터에 있다 (이름이 바뀌면 안내가 조용히 사라지지 않게)", () => {
    const titles = new Set(places.map((p) => p.title));
    for (const t of GUIDED_TITLES) expect(titles).toContain(t);
  });

  // 트윈쉽스 참고자료의 "공식 링크" 칸에 있는 운영처 주소 (참고자료 그대로라 몇 곳은 http)
  const REFERENCE_LINKS = [
    "https://jejuseaworld.co.kr/",
    "http://www.seongsanpocruise.co.kr/",
    "http://www.gimnyeongyacht.co.kr/",
    "https://www.jejuyr.co.kr/bbs/page.php?hid=page1",
    "https://www.submarine.co.kr/submarine/egovSubmarineList.do",
    "https://seogwipocruise.com/22",
    "https://www.resom.co.kr/pacific/",
    "http://www.resom.co.kr/pacific/jetboat/divingzet.asp",
    "https://komsa.or.kr/prog/pssgCurState/kor/sub03_0202/list.do?jbcd=G",
    "https://www.jeju.go.kr/haenyeo/index.htm",
  ];

  it("링크는 확인한 공식 사이트(비짓제주 · 해운조합) 또는 참고자료의 공식 링크로만 간다", () => {
    for (const p of places) {
      for (const link of guideFor(p)?.links ?? []) {
        if (REFERENCE_LINKS.includes(link.url)) continue;
        expect(link.url).toMatch(/^https:\/\/(www\.visitjeju\.net\/kr\/detail\/view\?contentsid=|island\.theksa\.co\.kr\/)/);
        expect(link.label).not.toBe("");
      }
    }
  });

  it("확인할 것(운항 시간·요금·개방 여부)이 있으면 공식 링크도 반드시 있다", () => {
    for (const p of places) {
      const g = guideFor(p);
      if (g && g.needs.length > 0) expect(g.links.length).toBeGreaterThan(0);
    }
  });

  it("배를 타는 포구는 운항 시간·요금 안내가 있다", () => {
    for (const p of places.filter((p) => p.kind === "포구" && p.tags.includes("배 타기"))) {
      expect(guideFor(p)?.needs.join(" ")).toContain("운항 시간");
    }
  });

  it("해녀 태그가 있는 포구는 표에 없어도 해녀 주의가 붙고, 해녀 식당가(맛집)는 붙지 않는다", () => {
    expect(guideFor(byTitle("법환포구"))?.cautions).toEqual(["해녀"]);
    expect(guideFor(byTitle("김녕항"))?.cautions).toEqual(["해녀"]);
    expect(guideFor(byTitle("세화 해녀 식당가"))).toBeNull();
  });

  it("보호구역은 보호구역 주의, 아무 안내도 없는 곳은 null", () => {
    expect(guideFor(byTitle("성산일출봉"))?.cautions).toContain("보호구역");
    expect(guideFor(byTitle("함덕해수욕장"))).toBeNull();
  });

  it("새 장소: 생태·산방산은 보호구역 주의, 해녀박물관은 전시관이라 해녀 '보기만' 주의를 붙이지 않음", () => {
    expect(guideFor(byTitle("토끼섬 문주란 자생지"))?.cautions).toEqual(["보호구역"]);
    expect(guideFor(byTitle("문섬 연산호 군락"))?.cautions).toEqual(["보호구역"]);
    expect(guideFor(byTitle("제주해녀박물관"))?.cautions).toEqual([]);
    expect(guideFor(byTitle("하도어촌체험휴양마을"))?.cautions).toEqual(["해녀"]);
  });
});
