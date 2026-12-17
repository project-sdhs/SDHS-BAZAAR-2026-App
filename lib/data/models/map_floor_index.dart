import 'map_floor.dart';
import 'map_marker.dart';

/// 서버 층 id → 화면 층([MapFloor]) 매핑.
///
/// `GET /booths/locations` 위치 트리(건물 → 층)에서 만듭니다. 건물이 달라도 같은 층수면 같은
/// 버튼으로 모입니다 (본관 1층 id 1 · 신관 1층 id 11 → 1F).
class MapFloorIndex {
  const MapFloorIndex(this.byFloorId);

  /// 위치 트리 JSON 으로 만듭니다. 어느 화면 층에도 맞지 않는 층은 빠집니다.
  ///
  /// 각 층은 명세의 `Floor` 모양 `{id, level, label, mapImageUrl, widthM, heightM, zones}`
  /// 입니다. 실내 층은 숫자 `level` 로, 운동장은 건물 이름이나 층 `label` 로 구분합니다.
  factory MapFloorIndex.fromLocations(List<dynamic> buildings) {
    final byFloorId = <int, MapFloor>{};
    for (final building in buildings.cast<Map<String, dynamic>>()) {
      final buildingName = building['name'] as String?;
      for (final floor
          in (building['floors'] as List<dynamic>? ?? const [])
              .cast<Map<String, dynamic>>()) {
        final mapped = MapFloor.ofLocation(
          level: floor['level'] as int?,
          label: floor['label'] as String?,
          buildingName: buildingName,
        );
        if (mapped != null) byFloorId[floor['id']! as int] = mapped;
      }
    }
    return MapFloorIndex(byFloorId);
  }

  final Map<int, MapFloor> byFloorId;

  /// 부스가 있는 화면 층. 위치 트리에 없는 층이면 null 이라 어느 층에도 보이지 않습니다.
  MapFloor? floorOf(MapMarker marker) => byFloorId[marker.floorId];

  /// [floor] 에 있는 부스인지
  bool contains(MapFloor floor, MapMarker marker) => floorOf(marker) == floor;
}
