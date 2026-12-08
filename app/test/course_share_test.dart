import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/logic/course_share.dart';

void main() {
  test('조건을 웹 주소에 담는다 (웹 lib/courseShare.test.ts 와 같은 주소)', () {
    final path = courseSharePath(
      duration: '반나절',
      area: '서부',
      tastes: ['view', 'food'],
      picked: ['노을', '카페'],
      companion: '연인과',
      variant: 2,
      mode: 'walk',
    );
    expect(
      path,
      '/coast/course?d=%EB%B0%98%EB%82%98%EC%A0%88&a=%EC%84%9C%EB%B6%80&t=view,food&tag=%EB%85%B8%EC%9D%84,%EC%B9%B4%ED%8E%98&w=%EC%97%B0%EC%9D%B8%EA%B3%BC&v=2&m=walk',
    );
  });

  test('기본값은 빼고, 빈칸이 있는 태그는 웹처럼 +', () {
    expect(courseSharePath(duration: '하루', area: '동부', tastes: [], picked: [], companion: null, variant: 0, mode: 'car'), '/coast/course');
    expect(
      courseSharePath(duration: '하루', area: '동부', tastes: ['play'], picked: ['배·물 체험'], companion: null, variant: 0, mode: 'car'),
      '/coast/course?t=play&tag=%EB%B0%B0%C2%B7%EB%AC%BC+%EC%B2%B4%ED%97%98',
    );
  });
}
