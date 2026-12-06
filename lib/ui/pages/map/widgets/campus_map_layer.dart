import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/map_marker.dart';
import '../map_clusters.dart';
import '../map_projection.dart';
import 'map_marker_view.dart';

/// 3D 지도를 쓸 수 없을 때(웹 · 위젯 테스트 · 3D 지도 실패) 쓰는 2D 대체 레이어.
///
/// 마커 위치는 층 지도 이미지 영역 기준입니다 ([projectMapPoint]).
/// 화면에서 [clusterRadius] 안으로 겹치는 마커는 클러스터로 묶습니다.
class CampusMapLayer extends StatelessWidget {
  const CampusMapLayer({
    super.key,
    required this.markers,
    this.selectedBoothId,
    this.onBoothTap,
    this.onClusterTap,
    this.floorAspectRatio = defaultFloorAspectRatio,
  });

  /// assets/maps/campus.json 2F 의 가로:세로 (약 68m × 39m).
  /// 층 정보(`widthM` · `heightM`)를 서버에서 받게 되면 그 값을 넘깁니다.
  static const double defaultFloorAspectRatio = 68 / 39;

  /// 마커 위치끼리 이만큼보다 가까우면 하나로 묶습니다 (마커 높이 34 + 여유).
  static const double clusterRadius = 48;

  final List<MapMarker> markers;
  final int? selectedBoothId;
  final ValueChanged<MapMarker>? onBoothTap;
  final ValueChanged<List<MapMarker>>? onClusterTap;

  /// 층 지도 이미지의 가로 ÷ 세로.
  final double floorAspectRatio;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surface,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final viewport = constraints.biggest;
          // 선택된 마커는 groupByDistance 가 맨 뒤에 두므로 맨 위에 그려집니다.
          final groups = groupByDistance(
            markers,
            (marker) => projectMapPoint(
              marker.x,
              marker.y,
              viewport,
              aspectRatio: floorAspectRatio,
            ),
            radius: clusterRadius,
            selectedBoothId: selectedBoothId,
          );
          return Stack(
            fit: StackFit.expand,
            children: [
              for (final (group, point) in groups)
                Positioned(
                  key: ValueKey(group.key),
                  left: point.dx,
                  top: point.dy,
                  child: FractionalTranslation(
                    // 부스 마커는 꼬리 끝, 클러스터는 가운데가 위치에 옵니다.
                    translation: group.isCluster
                        ? const Offset(-0.5, -0.5)
                        : const Offset(-0.5, -1),
                    child: MapMarkerView(
                      group: group,
                      selectedBoothId: selectedBoothId,
                      onBoothTap: onBoothTap,
                      onClusterTap: onClusterTap,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
