import 'dart:ui';

import '../../../data/models/map_marker.dart';

/// 지도에 한 자리로 그리는 마커 묶음. 하나면 부스 마커, 둘 이상이면 클러스터입니다.
class MarkerGroup {
  MarkerGroup(this.markers) : assert(markers.isNotEmpty);

  final List<MapMarker> markers;

  bool get isCluster => markers.length > 1;

  /// 그룹을 화면에서 구분하는 키. 첫 마커의 부스 id 를 씁니다.
  String get key => isCluster
      ? 'cluster-${markers.first.boothId}'
      : 'booth-${markers.first.boothId}';

  bool contains(int? boothId) =>
      boothId != null && markers.any((marker) => marker.boothId == boothId);
}

/// 화면 위치가 [radius] 안으로 겹치는 마커를 하나로 묶습니다 (2D 레이어).
///
/// 앞에서부터 차례로, 이미 있는 묶음 중 처음 마커와 [radius] 안에 있는 묶음에 넣습니다.
/// [selectedBoothId] 마커는 선택이 보이도록 묶지 않고 따로 둡니다.
/// 돌려주는 위치는 묶음 안 마커들의 화면 위치 평균입니다.
List<(MarkerGroup, Offset)> groupByDistance(
  Iterable<MapMarker> markers,
  Offset Function(MapMarker marker) project, {
  required double radius,
  int? selectedBoothId,
}) {
  final anchors = <Offset>[];
  final groups = <List<MapMarker>>[];
  final points = <List<Offset>>[];
  final selected = <(MarkerGroup, Offset)>[];

  for (final marker in markers) {
    final point = project(marker);
    if (marker.boothId == selectedBoothId) {
      selected.add((MarkerGroup([marker]), point));
      continue;
    }
    final index = anchors.indexWhere(
      (anchor) => (anchor - point).distance < radius,
    );
    if (index == -1) {
      anchors.add(point);
      groups.add([marker]);
      points.add([point]);
    } else {
      groups[index].add(marker);
      points[index].add(point);
    }
  }

  return [
    for (var i = 0; i < groups.length; i++)
      (MarkerGroup(groups[i]), _average(points[i])),
    ...selected,
  ];
}

/// 같은 방([MapMarker.spaceId])에 있는 마커를 하나로 묶습니다 (3D 레이어).
///
/// 3D 엔진은 방마다 마커 자리 하나만 주므로 방 단위로 묶습니다. spaceId 가 없는 마커는 뺍니다.
Map<String, MarkerGroup> groupBySpace(Iterable<MapMarker> markers) {
  final bySpace = <String, List<MapMarker>>{};
  for (final marker in markers) {
    final spaceId = marker.spaceId;
    if (spaceId != null) (bySpace[spaceId] ??= []).add(marker);
  }
  return {
    for (final MapEntry(:key, :value) in bySpace.entries)
      key: MarkerGroup(value),
  };
}

Offset _average(List<Offset> points) {
  var sum = Offset.zero;
  for (final point in points) {
    sum += point;
  }
  return sum / points.length.toDouble();
}
