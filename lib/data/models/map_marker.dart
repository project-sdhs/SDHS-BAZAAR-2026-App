import 'dart:ui';

import 'booth_category.dart';

sealed class MapMarker {
  const MapMarker({required this.id, required this.position, this.spaceId});

  final String id;

  /// 2D 대체 레이어에서 쓰는 위치. 지도 영역 대비 비율(0~1).
  final Offset position;

  /// 3D 지도(assets/maps/campus.json)의 공간 ID. 마커가 이 방 위에 붙습니다.
  final String? spaceId;
}

class BoothMapMarker extends MapMarker {
  const BoothMapMarker({
    required super.id,
    required super.position,
    super.spaceId,
    required this.name,
    required this.category,
  });

  final String name;
  final BoothCategory category;
}

class ClusterMapMarker extends MapMarker {
  const ClusterMapMarker({
    required super.id,
    required super.position,
    super.spaceId,
    required this.count,
  }) : assert(count > 1);

  final int count;
}
