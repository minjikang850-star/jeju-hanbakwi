// 이야기 한 꼭지: 제주 해녀 (트윈쉽스 참고자료 3.6). 바당올레 장소 중 해녀와 이어지는 곳과 그 한 줄.
// 줄은 참고자료의 장소 카드(E06~E10 · N08 · E07)와 우리 데이터의 한 줄 소개에서만 가져옵니다. 지어내지 않습니다.
// 장소 이름은 coast-sample.json 의 title 과 같아야 합니다 (story.test.ts 가 검사).

export type StoryPlace = { title: string; line: string };

export const HAENYEO_PLACES: StoryPlace[] = [
  { title: "법환포구", line: "해녀 마을의 작은 포구예요. 법환 어촌계 해녀가 참여하는 해녀문화 체험 공간이 있어요(운영·예약은 운영처 확인)." },
  { title: "김녕항", line: "해녀들이 물질을 나가는 모습을 볼 수 있는 동쪽 포구예요." },
  { title: "성산일출봉", line: "일출봉 아래 해안에서 해녀의 물질을 시연·소개하는 프로그램이 열려요(기상 따라 변동)." },
  { title: "제주해녀박물관", line: "물질 도구와 생활유물로 해녀의 일과 삶을 만나는 곳이에요(촬영 조건은 전시별 확인)." },
  { title: "하도어촌체험휴양마을", line: "해녀 물질·원담·불턱 문화를 체험으로 소개하는 어촌이에요. 안내된 범위만 다녀요." },
  { title: "섯동네해녀의집 (우도)", line: "우도 해녀와 지역 해산물 요리를 함께 만나는 곳이에요(당일 메뉴·원산지는 현장 확인)." },
  { title: "세화 해녀 식당가", line: "해녀가 잡은 성게·소라로 국수와 덮밥을 내는 식당이 모여 있어요. 같은 구좌읍에 제주해녀박물관이 있어요." },
];

/** 이 장소가 해녀 이야기와 이어지면 그 한 줄, 아니면 null */
export function storyLineFor(title: string): string | null {
  return HAENYEO_PLACES.find((p) => p.title === title)?.line ?? null;
}
