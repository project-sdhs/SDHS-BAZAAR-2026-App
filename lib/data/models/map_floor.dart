import 'map_marker.dart';

/// 지도에서 고를 수 있는 층 (위에서 아래 순서).
///
/// [floorId] 는 `GET /booths/map` 의 `floorId` 값입니다. 2층(12)만 더미로 확인했고,
/// 나머지는 서버 SRV-24 연동 때 실제 값으로 맞춰야 합니다.
enum MapFloor {
  floor3(label: '3F', floorId: 13, mapFloorId: '3F'),
  floor2(label: '2F', floorId: 12, mapFloorId: '2F'),
  floor1(label: '1F', floorId: 11, mapFloorId: '1F'),
  playground(label: '운동장', floorId: 10);

  const MapFloor({required this.label, required this.floorId, this.mapFloorId});

  /// 층 선택 버튼에 쓰는 글자
  final String label;

  /// 서버 층 id
  final int floorId;

  /// 3D 지도(assets/maps/campus.json)의 층 id. 실내가 아닌 운동장은 null 이라 2D 로 보여 줍니다.
  final String? mapFloorId;

  /// 처음 지도를 열 때 보여 주는 층
  static const MapFloor initial = MapFloor.floor2;

  /// 서버 층 id 에 맞는 층. 모르는 id 면 null.
  static MapFloor? ofFloorId(int floorId) {
    for (final floor in values) {
      if (floor.floorId == floorId) return floor;
    }
    return null;
  }

  /// 이 층에 있는 부스만
  bool contains(MapMarker marker) => marker.floorId == floorId;
}
