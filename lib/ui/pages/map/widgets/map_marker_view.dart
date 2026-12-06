import 'package:flutter/material.dart';

import '../../../../data/models/map_marker.dart';
import '../../../components/basic/booth_category_icon.dart';
import '../map_clusters.dart';
import 'booth_marker.dart';
import 'cluster_marker.dart';

/// 2D 대체 레이어와 3D 지도 레이어가 함께 쓰는 마커 위젯.
///
/// 묶음에 부스가 하나면 [BoothMarker], 둘 이상이면 [ClusterMarker] 를 그립니다.
class MapMarkerView extends StatelessWidget {
  const MapMarkerView({
    super.key,
    required this.group,
    this.selectedBoothId,
    this.onBoothTap,
    this.onClusterTap,
  });

  final MarkerGroup group;
  final int? selectedBoothId;
  final ValueChanged<MapMarker>? onBoothTap;
  final ValueChanged<List<MapMarker>>? onClusterTap;

  @override
  Widget build(BuildContext context) {
    if (group.isCluster) {
      return ClusterMarker(
        count: group.markers.length,
        selected: group.contains(selectedBoothId),
        onTap: onClusterTap == null ? null : () => onClusterTap!(group.markers),
      );
    }
    final booth = group.markers.single;
    return BoothMarker(
      name: booth.name,
      icon: BoothCategoryIcon.of(booth.category),
      selected: booth.boothId == selectedBoothId,
      onTap: onBoothTap == null ? null : () => onBoothTap!(booth),
    );
  }
}
