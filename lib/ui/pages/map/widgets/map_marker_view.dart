import 'package:flutter/material.dart';

import '../../../../data/models/map_marker.dart';
import '../../../components/basic/booth_category_icon.dart';
import 'booth_marker.dart';
import 'cluster_marker.dart';

/// 2D 대체 레이어와 3D 지도 레이어가 함께 쓰는 마커 위젯.
class MapMarkerView extends StatelessWidget {
  const MapMarkerView({
    super.key,
    required this.marker,
    this.selectedBoothId,
    this.onBoothTap,
    this.onClusterTap,
  });

  final MapMarker marker;
  final String? selectedBoothId;
  final ValueChanged<BoothMapMarker>? onBoothTap;
  final ValueChanged<ClusterMapMarker>? onClusterTap;

  @override
  Widget build(BuildContext context) => switch (marker) {
    final BoothMapMarker booth => BoothMarker(
      name: booth.name,
      icon: booth.category.icon,
      selected: booth.id == selectedBoothId,
      onTap: onBoothTap == null ? null : () => onBoothTap!(booth),
    ),
    final ClusterMapMarker cluster => ClusterMarker(
      count: cluster.count,
      onTap: onClusterTap == null ? null : () => onClusterTap!(cluster),
    ),
  };
}
