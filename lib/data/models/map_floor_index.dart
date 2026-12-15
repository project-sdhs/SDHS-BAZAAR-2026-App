import 'map_floor.dart';
import 'map_marker.dart';

/// 서버 층 id → 화면 층([MapFloor]) 매핑.
///
/// `GET /booths/locations` 위치 트리(건물 → 층)에서 만듭니다. 건물이 달라도 같은 층수면 같은
/// 버튼으로 모입니다 (본관 1층 id 1 · 신관 1층 id 11 → 1F).
class MapFloorIndex {
  const MapFloorIndex(this.byFloorId);

  /// 위치 트리 JSON 으로 만듭니다. 이름을 알 수 없는 층은 빠집니다.
  ///
  /// 응답 모양은 `[{id, name, floors: [{id, name}]}]` 로 가정했습니다. 실제 명세와 키 이름이
  /// 다르면 여기만 맞추면 됩니다.
  factory MapFloorIndex.fromLocations(List<dynamic> buildings) {
    final byFloorId = <int, MapFloor>{};
    for (final building in buildings.cast<Map<String, dynamic>>()) {
      for (final floor
          in (building['floors'] as List<dynamic>? ?? const [])
              .cast<Map<String, dynamic>>()) {
        final mapped = MapFloor.ofLocationName(floor['name']! as String);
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
