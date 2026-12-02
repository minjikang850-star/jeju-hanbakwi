// 장소 한 곳의 상세 화면에서 쓰는 순수 함수. 웹의 web/src/lib/place.ts 를 옮겼습니다.
import '../models/coast_place.dart';
import 'course.dart';

/// 일출·일몰 명소. 해시태그 "일출" 이 있으면 일출 명소, "노을" 이 있으면 일몰 명소입니다. (둘 다일 수 있음)
List<String> sunSpots(CoastPlace place) => [
      if (place.tags.contains('일출')) '일출',
      if (place.tags.contains('노을')) '일몰',
    ];

typedef Nearby = ({CoastPlace place, double km});

/// 가까운 곳: 자기 자신을 빼고 직선거리가 가까운 순서로 limit 곳.
List<Nearby> nearbyPlaces(List<CoastPlace> all, CoastPlace place, {int limit = 4}) {
  final list = [
    for (final p in all)
      if (p.id != place.id) (place: p, km: distanceKm(place, p)),
  ];
  list.sort((a, b) {
    final byKm = a.km.compareTo(b.km);
    return byKm != 0 ? byKm : a.place.id.compareTo(b.place.id);
  });
  return list.take(limit).toList();
}

/// 카카오맵 링크 (앱·키 없이 여는 공개 주소). 지도에서 보기 / 여기까지 길찾기
String kakaoMapUrl(CoastPlace p) => 'https://map.kakao.com/link/map/${kakaoPoint(p)}';
String kakaoDirectionsUrl(CoastPlace p) => 'https://map.kakao.com/link/to/${kakaoPoint(p)}';
