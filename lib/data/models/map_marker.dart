import 'booth.dart';

/// 지도에 찍는 부스 한 곳 (`GET /booths/map` 의 `items` 한 개).
///
/// 클러스터는 서버가 주지 않습니다. 화면에서 마커끼리 겹칠 때 앱이 묶습니다
/// (`lib/ui/pages/map/map_clusters.dart`).
class MapMarker {
  const MapMarker({
    required this.boothId,
    required this.name,
    required this.category,
    required this.type,
    required this.status,
    required this.floorId,
    required this.x,
    required this.y,
    this.grade,
    this.spaceId,
    this.walkMinutes,
  }) : assert(grade == null || (grade >= 1 && grade <= 3));

  factory MapMarker.fromJson(Map<String, Object?> json) => MapMarker(
    boothId: json['boothId']! as int,
    name: json['name']! as String,
    category: json['category']! as String,
    type: BoothType.parse(json['type']! as String),
    status: BoothStatus.parse(json['status']! as String),
    grade: json['grade'] as int?,
    floorId: json['floorId']! as int,
    x: (json['x']! as num).toDouble(),
    y: (json['y']! as num).toDouble(),
    spaceId: json['spaceId'] as String?,
    walkMinutes: json['walkMinutes'] as int?,
  );

  final int boothId;
  final String name;

  /// 관리자가 적는 글자 (최대 10자, 기본값 `기타`). 아이콘은 아는 값에만 붙습니다.
  final String category;
  final BoothType type;
  final BoothStatus status;

  /// 운영하는 반의 학년. 특별 부스는 반이 없어서 null.
  final int? grade;

  final int floorId;

  /// 층 지도 이미지 기준 비율 좌표 (0~1). 화면 위치는 `projectMapPoint` 로 바꿉니다.
  final double x;
  final double y;

  /// 3D 지도(assets/maps/campus.json)의 방 id. 마커가 이 방 위에 붙습니다.
  ///
  /// 아직 API 에 없는 값이라 더미에서만 채웁니다. null 이면 3D 지도에 그리지 않습니다.
  final String? spaceId;

  /// 지금 자리에서 걸어가는 데 걸리는 시간 (분). 바텀시트의 `거리순` 정렬 · `도보 N분` 에 씁니다.
  ///
  /// `spaceId` 처럼 아직 API 에 없는 값이라 더미에서만 채웁니다. null 이면 맨 뒤로 보내고 글자를 숨깁니다.
  final int? walkMinutes;
}
