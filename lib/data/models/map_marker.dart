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
    this.distanceM,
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
    distanceM: (json['distanceM'] as num?)?.toDouble(),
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

  /// 내 위치에서 부스까지 거리 (m). 바텀시트 `거리순` 정렬 기준입니다.
  ///
  /// 내 위치(`x` · `y` · `myFloorId`)를 넘겨 요청하면 서버가 채우고 거리순으로 줍니다.
  /// 넘기지 않으면 null 이고, 그때는 서버가 준 순서를 그대로 둡니다.
  final double? distanceM;

  /// 내 위치에서 걸어가는 시간 (분, 서버가 올림한 값). 카드의 `도보 N분` 표시에만 씁니다.
  ///
  /// 올림한 값이라 거리가 달라도 같을 수 있어서 정렬에는 쓰지 않습니다 ([distanceM] 사용).
  /// [distanceM] 처럼 내 위치를 넘기지 않으면 null 이고, 그때는 글자를 숨깁니다.
  final int? walkMinutes;
}
