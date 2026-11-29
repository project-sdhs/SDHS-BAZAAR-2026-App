import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/dummy/map_markers_dummy.dart';
import '../../../data/models/map_marker.dart';
import 'widgets/campus_3d_map_layer.dart';
import 'widgets/campus_map_layer.dart';

class MapPage extends StatefulWidget {
  const MapPage({
    super.key,
    this.markers = mapMarkersDummy,
    this.initialSelectedBoothId = 'booth-2-3',
    this.use3DMap,
  });

  final List<MapMarker> markers;
  final String? initialSelectedBoothId;

  /// null 이면 플랫폼이 지원할 때만 3D 지도를 씁니다. 위젯 테스트에서는 false 로 둡니다.
  final bool? use3DMap;

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  late String? _selectedBoothId = widget.initialSelectedBoothId;

  void _selectBooth(BoothMapMarker booth) =>
      setState(() => _selectedBoothId = booth.id);

  @override
  Widget build(BuildContext context) {
    final use3DMap = widget.use3DMap ?? Campus3DMapLayer.isSupported;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: use3DMap
          ? Campus3DMapLayer(
              markers: widget.markers,
              selectedBoothId: _selectedBoothId,
              onBoothTap: _selectBooth,
            )
          : CampusMapLayer(
              markers: widget.markers,
              selectedBoothId: _selectedBoothId,
              onBoothTap: _selectBooth,
            ),
    );
  }
}
