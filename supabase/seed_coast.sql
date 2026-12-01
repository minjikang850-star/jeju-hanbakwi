-- seed_coast.sql — 해안·포구 임시 데이터 (47곳)
-- 33~47번은 더미입니다: 실제 있는 해변·포구 이름에 소개·좌표(어림값)·태그를 학습용으로 적었습니다. 공공데이터(해수욕장현황 등)를 받으면 그 값으로 바꿉니다.
-- id 는 웹 JSON 의 id 와 같게 직접 넣습니다. (같은 곳이 웹과 서버에서 같은 번호)
-- 003_coast_places.sql 다음에 실행합니다. 같은 source_id 는 덮어쓰므로 여러 번 실행해도 안전합니다.
-- 웹의 web/src/lib/coast-sample.json 과 같은 내용입니다. (학습용 값 — 소개·좌표는 검수하지 않음)
-- 사진은 저작권 걱정 없는 것(CC0·퍼블릭 도메인)과 공공누리 제1유형만 넣었고 출처는 docs/photo-credits.md 에 있습니다.

insert into public.coast_places
  (id, source, source_id, title, kind, area, address, lat, lng, one_liner, tags, image_url, image_credit, image_source_url)
values
  (1, 'sample', 'C001', '함덕해수욕장', '해변', '동부', '제주시 조천읍', 33.5432, 126.6697, '에메랄드빛 얕은 바다 옆으로 서우봉 산책로가 이어지는 해변입니다.', array['해수욕','산책']::text[], 'https://thumb.wikimedia.org/wikipedia/commons/thumb/0/0e/Hamdeok_Beach.jpg/960px-Hamdeok_Beach.jpg', 'Hong Da Hyeon · CC0', 'https://commons.wikimedia.org/wiki/File:Hamdeok_Beach.jpg'),
  (2, 'sample', 'C002', '협재해수욕장', '해변', '서부', '제주시 한림읍', 33.394, 126.2397, '하얀 모래와 맑은 물빛 너머로 비양도가 보이는 해변입니다.', array['해수욕','노을']::text[], null, null, null),
  (3, 'sample', 'C003', '김녕해수욕장', '해변', '동부', '제주시 구좌읍', 33.5578, 126.759, '너른 모래밭과 투명한 바다가 펼쳐지는 동쪽 해변입니다.', array['해수욕']::text[], null, null, null),
  (4, 'sample', 'C004', '중문색달해수욕장', '해변', '서귀포시', '서귀포시 색달동', 33.2447, 126.4113, '파도가 좋아 서핑하는 사람이 많이 찾는 남쪽 해변입니다.', array['서핑','해수욕']::text[], 'https://thumb.wikimedia.org/wikipedia/commons/thumb/1/1c/%EC%A0%9C%EC%A3%BC_%EC%A4%91%EB%AC%B8%EA%B4%80%EA%B4%91%EB%8B%A8%EC%A7%80_%EC%83%89%EB%8B%AC%ED%95%B4%EB%B3%80.jpg/960px-%EC%A0%9C%EC%A3%BC_%EC%A4%91%EB%AC%B8%EA%B4%80%EA%B4%91%EB%8B%A8%EC%A7%80_%EC%83%89%EB%8B%AC%ED%95%B4%EB%B3%80.jpg', '대한민국역사박물관 현대사아카이브 · 공공누리 제1유형', 'https://commons.wikimedia.org/wiki/File:%EC%A0%9C%EC%A3%BC_%EC%A4%91%EB%AC%B8%EA%B4%80%EA%B4%91%EB%8B%A8%EC%A7%80_%EC%83%89%EB%8B%AC%ED%95%B4%EB%B3%80.jpg'),
  (5, 'sample', 'C005', '이호테우해수욕장', '해변', '제주시', '제주시 이호일동', 33.498, 126.453, '공항에서 가깝고, 말 모양 등대 뒤로 지는 노을이 예쁜 해변입니다.', array['노을','해수욕']::text[], null, null, null),
  (6, 'sample', 'C006', '표선해수욕장', '해변', '동부', '서귀포시 표선면', 33.326, 126.837, '물이 빠지면 둥글고 너른 백사장이 드러나는 해변입니다.', array['산책','해수욕']::text[], null, null, null),
  (7, 'sample', 'C007', '성산일출봉', '해안 명소', '동부', '서귀포시 성산읍', 33.4581, 126.9426, '바다 위로 솟은 분화구에 올라 해 뜨는 모습을 보는 곳입니다.', array['일출','지질']::text[], 'https://thumb.wikimedia.org/wikipedia/commons/thumb/f/fc/Seongsan_Ilchulbong_01.jpg/960px-Seongsan_Ilchulbong_01.jpg', 'Bernard Gagnon · CC0', 'https://commons.wikimedia.org/wiki/File:Seongsan_Ilchulbong_01.jpg'),
  (8, 'sample', 'C008', '섭지코지', '해안 명소', '동부', '서귀포시 성산읍', 33.424, 126.93, '바다로 길게 뻗은 땅끝을 따라 등대까지 걷는 산책길입니다.', array['산책']::text[], null, null, null),
  (9, 'sample', 'C009', '용머리해안', '해안 명소', '서부', '서귀포시 안덕면', 33.232, 126.315, '오랜 세월 쌓인 사암층 절벽 아래를 걷는 해안입니다. 물때와 날씨에 따라 들어갈 수 없는 날이 있어요.', array['지질']::text[], 'https://thumb.wikimedia.org/wikipedia/commons/thumb/b/ba/Yongmeori_Coast.jpg/960px-Yongmeori_Coast.jpg', 'Bernard Gagnon · CC0', 'https://commons.wikimedia.org/wiki/File:Yongmeori_Coast.jpg'),
  (10, 'sample', 'C010', '대포동 주상절리대', '해안 명소', '서귀포시', '서귀포시 대포동', 33.2378, 126.425, '육각형 돌기둥이 바닷가에 병풍처럼 늘어선 곳입니다.', array['지질']::text[], 'https://thumb.wikimedia.org/wikipedia/commons/thumb/5/56/Daepo_Jusangjeolli_Cliff_01.jpg/960px-Daepo_Jusangjeolli_Cliff_01.jpg', 'Bernard Gagnon · CC0', 'https://commons.wikimedia.org/wiki/File:Daepo_Jusangjeolli_Cliff_01.jpg'),
  (11, 'sample', 'C011', '외돌개', '해안 명소', '서귀포시', '서귀포시 서홍동', 33.2397, 126.545, '바다 위에 홀로 선 바위를 보며 해안 절벽길을 걷는 곳입니다.', array['산책']::text[], null, null, null),
  (12, 'sample', 'C012', '한담해안산책로', '해안 명소', '서부', '제주시 애월읍', 33.46, 126.31, '바위 해안을 따라 굽이굽이 이어지는 짧은 산책로입니다.', array['산책','노을']::text[], null, null, null),
  (13, 'sample', 'C013', '송악산 둘레길', '해안 명소', '서부', '서귀포시 대정읍', 33.2, 126.29, '해안 절벽 위를 걸으며 형제섬과 산방산을 바라보는 길입니다.', array['산책']::text[], null, null, null),
  (14, 'sample', 'C014', '쇠소깍', '해안 명소', '서귀포시', '서귀포시 하효동', 33.252, 126.623, '민물과 바닷물이 만나는 깊은 계곡 물길입니다.', array['배 타기']::text[], null, null, null),
  (15, 'sample', 'C015', '용두암', '해안 명소', '제주시', '제주시 용담이동', 33.516, 126.512, '용이 머리를 들고 바다로 나가는 듯한 모양의 바위입니다.', array['지질']::text[], 'https://thumb.wikimedia.org/wikipedia/commons/thumb/c/c2/Yongduam_in_jeju.jpg/960px-Yongduam_in_jeju.jpg', 'Jeong seolah · CC0', 'https://commons.wikimedia.org/wiki/File:Yongduam_in_jeju.jpg'),
  (16, 'sample', 'C016', '도두항', '포구', '제주시', '제주시 도두일동', 33.507, 126.466, '알록달록한 해안도로와 도두봉이 가까운 작은 항구입니다.', array['노을','산책']::text[], null, null, null),
  (17, 'sample', 'C017', '한림항', '포구', '서부', '제주시 한림읍', 33.414, 126.262, '비양도로 가는 배가 오가는 서쪽 항구입니다.', array['배 타기']::text[], null, null, null),
  (18, 'sample', 'C018', '모슬포항', '포구', '서부', '서귀포시 대정읍', 33.214, 126.251, '가파도·마라도로 가는 배를 타는 남서쪽 항구입니다.', array['배 타기']::text[], null, null, null),
  (19, 'sample', 'C019', '서귀포항 · 새연교', '포구', '서귀포시', '서귀포시 서귀동', 33.238, 126.561, '항구와 새섬을 잇는 다리를 건너 섬 둘레를 걷는 곳입니다.', array['산책','노을']::text[], 'https://thumb.wikimedia.org/wikipedia/commons/thumb/6/65/Saeyeongyo_Bridge_01.jpg/960px-Saeyeongyo_Bridge_01.jpg', 'Bernard Gagnon · CC0', 'https://commons.wikimedia.org/wiki/File:Saeyeongyo_Bridge_01.jpg'),
  (20, 'sample', 'C020', '법환포구', '포구', '서귀포시', '서귀포시 법환동', 33.237, 126.515, '해녀 마을의 작은 포구로, 앞바다에 범섬이 보입니다.', array['해녀']::text[], null, null, null),
  (21, 'sample', 'C021', '성산항', '포구', '동부', '서귀포시 성산읍', 33.474, 126.931, '우도로 가는 배를 타는 동쪽 항구입니다.', array['배 타기']::text[], 'https://thumb.wikimedia.org/wikipedia/commons/thumb/6/68/Seongsan_Harbor.JPG/960px-Seongsan_Harbor.JPG', 'Abasaa · Public domain', 'https://commons.wikimedia.org/wiki/File:Seongsan_Harbor.JPG'),
  (22, 'sample', 'C022', '오조포구', '포구', '동부', '서귀포시 성산읍', 33.462, 126.92, '잔잔한 물 위로 성산일출봉이 비치는 조용한 포구입니다.', array['일출','산책']::text[], null, null, null),
  (23, 'sample', 'C023', '동문재래시장', '맛집', '제주시', '제주시 일도일동', 33.512, 126.526, '회, 귤, 간식을 한곳에서 골라 먹을 수 있는 오래된 시장입니다.', array['시장']::text[], 'https://thumb.wikimedia.org/wikipedia/commons/thumb/d/dd/Dongmun_Market_01.JPG/960px-Dongmun_Market_01.JPG', 'Abasaa · Public domain', 'https://commons.wikimedia.org/wiki/File:Dongmun_Market_01.JPG'),
  (24, 'sample', 'C024', '서부두 횟집 거리', '맛집', '제주시', '제주시 건입동', 33.518, 126.53, '항구 옆에 횟집이 모여 있어 바다를 보며 식사하기 좋은 거리입니다.', array['회']::text[], 'https://thumb.wikimedia.org/wikipedia/commons/thumb/8/85/Breakwater_road%2C_Jeju_Port_%281%29.jpg/960px-Breakwater_road%2C_Jeju_Port_%281%29.jpg', '대한민국역사박물관 현대사아카이브 · 공공누리 제1유형', 'https://commons.wikimedia.org/wiki/File:Breakwater_road,_Jeju_Port_(1).jpg'),
  (25, 'sample', 'C025', '도두항 앞 식당가', '맛집', '제주시', '제주시 도두일동', 33.506, 126.468, '항구 바로 앞이라 물회·회 같은 바다 음식을 먹기 좋은 곳입니다.', array['회']::text[], null, null, null),
  (26, 'sample', 'C026', '함덕 해변 앞 카페·식당', '맛집', '동부', '제주시 조천읍', 33.542, 126.669, '해변을 바라보며 쉬어 가기 좋은 카페와 식당이 늘어서 있습니다.', array['카페']::text[], null, null, null),
  (27, 'sample', 'C027', '성산항 앞 식당가', '맛집', '동부', '서귀포시 성산읍', 33.472, 126.929, '우도 배를 기다리며 해산물 요리를 먹기 좋은 곳입니다.', array['해산물']::text[], 'https://thumb.wikimedia.org/wikipedia/commons/thumb/f/f8/Seongsan%2C_Jeju_Island.jpg/960px-Seongsan%2C_Jeju_Island.jpg', 'Bernard Gagnon · CC0', 'https://commons.wikimedia.org/wiki/File:Seongsan,_Jeju_Island.jpg'),
  (28, 'sample', 'C028', '한담 카페 거리', '맛집', '서부', '제주시 애월읍', 33.462, 126.312, '해안 산책로 옆으로 바다가 보이는 카페가 모여 있습니다.', array['카페']::text[], null, null, null),
  (29, 'sample', 'C029', '한림항 앞 식당가', '맛집', '서부', '제주시 한림읍', 33.413, 126.264, '항구 근처에서 그날 들어온 해산물을 맛보기 좋은 곳입니다.', array['해산물']::text[], null, null, null),
  (30, 'sample', 'C030', '모슬포항 식당가', '맛집', '서부', '서귀포시 대정읍', 33.215, 126.253, '겨울이면 방어 철이라 회를 찾는 사람이 많은 항구 식당가입니다.', array['회']::text[], null, null, null),
  (31, 'sample', 'C031', '서귀포매일올레시장', '맛집', '서귀포시', '서귀포시 서귀동', 33.249, 126.564, '회, 귤, 길거리 간식을 골라 먹는 서귀포 시내 시장입니다.', array['시장']::text[], null, null, null),
  (32, 'sample', 'C032', '중문관광단지 식당가', '맛집', '서귀포시', '서귀포시 색달동', 33.248, 126.412, '해변과 주상절리 사이에서 끼니를 해결하기 좋은 곳입니다.', array['해산물']::text[], 'https://thumb.wikimedia.org/wikipedia/commons/thumb/1/19/%EC%A0%9C%EC%A3%BC_%EC%A4%91%EB%AC%B8%EA%B4%80%EA%B4%91%EB%8B%A8%EC%A7%80_%EB%8D%94%EC%87%BC%EC%96%B4%ED%98%B8%ED%85%94%EC%A0%9C%EC%A3%BC%EC%99%80_%EC%A4%91%EB%AC%B8_%EC%83%89%EB%8B%AC%ED%95%B4%EB%B3%80.jpg/960px-%EC%A0%9C%EC%A3%BC_%EC%A4%91%EB%AC%B8%EA%B4%80%EA%B4%91%EB%8B%A8%EC%A7%80_%EB%8D%94%EC%87%BC%EC%96%B4%ED%98%B8%ED%85%94%EC%A0%9C%EC%A3%BC%EC%99%80_%EC%A4%91%EB%AC%B8_%EC%83%89%EB%8B%AC%ED%95%B4%EB%B3%80.jpg', '대한민국역사박물관 현대사아카이브 · 공공누리 제1유형', 'https://commons.wikimedia.org/wiki/File:%EC%A0%9C%EC%A3%BC_%EC%A4%91%EB%AC%B8%EA%B4%80%EA%B4%91%EB%8B%A8%EC%A7%80_%EB%8D%94%EC%87%BC%EC%96%B4%ED%98%B8%ED%85%94%EC%A0%9C%EC%A3%BC%EC%99%80_%EC%A4%91%EB%AC%B8_%EC%83%89%EB%8B%AC%ED%95%B4%EB%B3%80.jpg'),
  (33, 'sample', 'C033', '곽지해수욕장', '해변', '서부', '제주시 애월읍', 33.4507, 126.3053, '모래사장 한쪽에 바닷물이 솟는 노천탕 ''과물''이 있는 해변입니다.', array['해수욕','노을']::text[], 'https://thumb.wikimedia.org/wikipedia/commons/thumb/d/d4/Gwakji_Beach_in_Jeju_Island%2C_2022.jpg/960px-Gwakji_Beach_in_Jeju_Island%2C_2022.jpg', 'Jeong seolah · CC0', 'https://commons.wikimedia.org/wiki/File:Gwakji_Beach_in_Jeju_Island,_2022.jpg'),
  (34, 'sample', 'C034', '금능해수욕장', '해변', '서부', '제주시 한림읍', 33.3897, 126.2353, '협재 바로 옆, 물이 얕고 잔잔해 아이와 물놀이하기 좋은 해변입니다.', array['해수욕','노을']::text[], null, null, null),
  (35, 'sample', 'C035', '월정리해수욕장', '해변', '동부', '제주시 구좌읍', 33.5566, 126.7959, '하얀 모래와 옥빛 바다 앞으로 카페가 줄지어 선 해변입니다.', array['해수욕','서핑']::text[], null, null, null),
  (36, 'sample', 'C036', '세화해수욕장', '해변', '동부', '제주시 구좌읍', 33.5254, 126.8605, '작고 조용한 해변으로, 바닷가를 따라 걷기 좋은 길이 이어집니다.', array['해수욕','산책']::text[], null, null, null),
  (37, 'sample', 'C037', '삼양해수욕장', '해변', '제주시', '제주시 삼양이동', 33.5257, 126.5866, '검은 모래로 알려진 해변으로, 제주시내에서 가깝습니다.', array['해수욕','산책']::text[], null, null, null),
  (38, 'sample', 'C038', '화순금모래해수욕장', '해변', '서부', '서귀포시 안덕면', 33.2393, 126.3349, '이름처럼 누런 모래가 펼쳐지고, 여름에는 용천수 풀장이 열리는 해변입니다.', array['해수욕']::text[], null, null, null),
  (39, 'sample', 'C039', '사계해안', '해안 명소', '서부', '서귀포시 안덕면', 33.2245, 126.296, '물이 빠지면 오랜 세월 굳은 퇴적층과 발자국 화석 지대가 드러나는 해안입니다.', array['지질','노을']::text[], null, null, null),
  (40, 'sample', 'C040', '광치기해변', '해안 명소', '동부', '서귀포시 성산읍', 33.452, 126.923, '썰물 때 드러나는 초록 이끼 바위 너머로 성산일출봉이 보이는 해변입니다.', array['일출','지질']::text[], null, null, null),
  (41, 'sample', 'C041', '수월봉', '해안 명소', '서부', '제주시 한경면', 33.2954, 126.1633, '화산재가 켜켜이 쌓인 절벽 아래를 걷는 지질 트레일과 노을 명소입니다.', array['지질','노을']::text[], null, null, null),
  (42, 'sample', 'C042', '자구내포구', '포구', '서부', '제주시 한경면', 33.311, 126.165, '차귀도로 가는 배가 뜨고, 오징어를 말리는 풍경이 남아 있는 포구입니다.', array['배 타기','노을']::text[], null, null, null),
  (43, 'sample', 'C043', '김녕항', '포구', '동부', '제주시 구좌읍', 33.559, 126.75, '해녀들이 물질을 나가는 모습을 볼 수 있는 동쪽 포구입니다.', array['해녀','산책']::text[], null, null, null),
  (44, 'sample', 'C044', '애월항', '포구', '서부', '제주시 애월읍', 33.466, 126.311, '한담해안산책로와 이어져, 노을 무렵 걷기 좋은 포구입니다.', array['노을','산책']::text[], 'https://thumb.wikimedia.org/wikipedia/commons/thumb/6/61/Aewol_in_Jeju.jpg/960px-Aewol_in_Jeju.jpg', 'Jeong seolah · CC0', 'https://commons.wikimedia.org/wiki/File:Aewol_in_Jeju.jpg'),
  (45, 'sample', 'C045', '애월 해안도로 카페 거리', '맛집', '서부', '제주시 애월읍', 33.463, 126.316, '바다를 내려다보는 큰 창의 카페와 브런치 가게가 모인 길입니다.', array['카페']::text[], 'https://thumb.wikimedia.org/wikipedia/commons/thumb/7/73/Aewol_in_Jeju_island.jpg/960px-Aewol_in_Jeju_island.jpg', 'Jeong seolah · CC0', 'https://commons.wikimedia.org/wiki/File:Aewol_in_Jeju_island.jpg'),
  (46, 'sample', 'C046', '월정리 카페 거리', '맛집', '동부', '제주시 구좌읍', 33.556, 126.797, '해변 바로 앞에 카페와 작은 식당이 늘어선 거리입니다.', array['카페']::text[], null, null, null),
  (47, 'sample', 'C047', '세화 해녀 식당가', '맛집', '동부', '제주시 구좌읍', 33.524, 126.858, '해녀가 잡은 성게·소라로 국수와 덮밥을 내는 식당이 모인 곳입니다.', array['해산물']::text[], null, null, null)
on conflict (source, source_id) do update set
  title            = excluded.title,
  kind             = excluded.kind,
  area             = excluded.area,
  address          = excluded.address,
  lat              = excluded.lat,
  lng              = excluded.lng,
  one_liner        = excluded.one_liner,
  tags             = excluded.tags,
  image_url        = excluded.image_url,
  image_credit     = excluded.image_credit,
  image_source_url = excluded.image_source_url,
  updated_at       = now();

-- 번호를 직접 넣었으니, 나중에 번호 없이 넣는 줄이 겹치지 않게 다음 번호를 가장 큰 번호 뒤로 옮깁니다.
select setval(pg_get_serial_sequence('public.coast_places', 'id'), (select max(id) from public.coast_places));
