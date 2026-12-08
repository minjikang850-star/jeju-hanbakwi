/// 서버에 저장한 나만의 바당길 (docs/api.md 의 GET /me/courses)
class MyCourse {
  final int id;
  final String title;
  final List<int> placeIds; // 들르는 순서대로
  final String createdAt;

  const MyCourse({required this.id, required this.title, required this.placeIds, required this.createdAt});

  factory MyCourse.fromJson(Map<String, dynamic> json) => MyCourse(
        id: json['id'] as int,
        title: json['title'] as String,
        placeIds: [for (final id in json['place_ids'] as List) (id as num).toInt()],
        createdAt: json['created_at'] as String? ?? '',
      );
}

/// 커서 페이징 한 묶음 (docs/api.md 의 GET /me/courses?cursor=&size=). nextCursor 가 null 이면 끝
class CoursePage {
  final List<MyCourse> items;
  final int? nextCursor;

  const CoursePage(this.items, this.nextCursor);

  factory CoursePage.fromJson(Map<String, dynamic> json) => CoursePage(
        [for (final item in json['items'] as List) MyCourse.fromJson(item as Map<String, dynamic>)],
        (json['next_cursor'] as num?)?.toInt(),
      );
}
