import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/map_marker.dart';
import 'map_marker_view.dart';

/// 3D 지도를 쓸 수 없는 환경(웹 · 위젯 테스트)에서 쓰는 2D 대체 레이어.
class CampusMapLayer extends StatelessWidget {
  const CampusMapLayer({
    super.key,
    required this.markers,
    this.selectedBoothId,
    this.onBoothTap,
    this.onClusterTap,
  });

  final List<MapMarker> markers;
  final String? selectedBoothId;
  final ValueChanged<BoothMapMarker>? onBoothTap;
  final ValueChanged<ClusterMapMarker>? onClusterTap;

  @override
  Widget build(BuildContext context) {
    final ordered = [
      ...markers.where((marker) => marker.id != selectedBoothId),
      ...markers.where((marker) => marker.id == selectedBoothId),
    ];

    return ColoredBox(
      color: AppColors.surface,
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          fit: StackFit.expand,
          children: [
            for (final marker in ordered)
              Positioned(
                key: ValueKey(marker.id),
                left: marker.position.dx * constraints.maxWidth,
                top: marker.position.dy * constraints.maxHeight,
                child: FractionalTranslation(
                  translation: switch (marker) {
                    BoothMapMarker() => const Offset(-0.5, -1),
                    ClusterMapMarker() => const Offset(-0.5, -0.5),
                  },
                  child: MapMarkerView(
                    marker: marker,
                    selectedBoothId: selectedBoothId,
                    onBoothTap: onBoothTap,
                    onClusterTap: onClusterTap,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
