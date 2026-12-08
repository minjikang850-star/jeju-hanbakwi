/// 서버에서 받아 오는 것의 상태. idle 은 "부를 필요가 없음"(예: 일출·일몰 명소가 아닌 곳)입니다.
enum LoadStatus { idle, loading, ready, error }
