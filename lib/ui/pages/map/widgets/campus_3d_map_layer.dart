import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:indoor_map/indoor_map.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/map_marker.dart';
import '../map_clusters.dart';
import 'map_marker_view.dart';

/// Rust 3D 실내 지도(indoor_map) 위에 부스 마커를 올리는 레이어. Android · iOS 전용.
///
/// 마커는 [MapMarker.spaceId] 의 방 위에 붙고, spaceId 가 없는 마커는 그리지 않습니다.
/// 같은 방에 부스가 여럿이면 클러스터 하나로 묶습니다.
///
/// 지도 파일을 못 읽거나 엔진이 준비되기 전에 오류가 나면 [onFailed] 를 부릅니다.
/// 부르는 쪽은 2D 레이어로 바꾸는 등으로 빈 화면이 남지 않게 해야 합니다.
class Campus3DMapLayer extends StatefulWidget {
  const Campus3DMapLayer({
    super.key,
    required this.markers,
    this.selectedBoothId,
    this.onBoothTap,
    this.onClusterTap,
    this.onFailed,
    this.mapAsset = defaultMapAsset,
    this.floor = defaultFloor,
  });

  static const String defaultMapAsset = 'assets/maps/campus.json';
  static const String defaultFloor = '2F';

  /// 엔진 기본 카메라는 건물 전체가 작게 보여서, 처음 열 때 이만큼 확대합니다.
  static const double initialZoom = 1.8;

  /// indoor_map 패키지가 지원하는 플랫폼에서만 true.
  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  final List<MapMarker> markers;
  final int? selectedBoothId;
  final ValueChanged<MapMarker>? onBoothTap;
  final ValueChanged<List<MapMarker>>? onClusterTap;

  /// 3D 지도를 보여 줄 수 없게 됐을 때 한 번 불립니다. 인자는 오류 내용입니다.
  final ValueChanged<String>? onFailed;
  final String mapAsset;

  /// 보여 줄 층 id (campus.json 의 floors[].id). 바꾸면 그 층으로 전환합니다.
  final String floor;

  @override
  State<Campus3DMapLayer> createState() => _Campus3DMapLayerState();
}

class _Campus3DMapLayerState extends State<Campus3DMapLayer> {
  final _controller = IndoorMapController();
  late Future<String> _mapJson = rootBundle.loadString(widget.mapAsset);

  /// onReady 전에는 컨트롤러 명령이 실패하므로, 층 전환은 준비된 뒤에만 보냅니다.
  bool _ready = false;
  bool _failed = false;

  @override
  void didUpdateWidget(covariant Campus3DMapLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mapAsset != widget.mapAsset) {
      _ready = false;
      _failed = false;
      _mapJson = rootBundle.loadString(widget.mapAsset);
    }
    if (_ready && oldWidget.floor != widget.floor) _showFloor(widget.floor);
  }

  Future<void> _showFloor(String floor) async {
    try {
      await _controller.showFloor(floor);
    } catch (error) {
      _onEngineError('$error');
    }
  }

  Future<void> _onReady() async {
    try {
      // 방 이름은 엔진 라벨 대신 앱 마커로 보여 줍니다.
      // 시안(map.png)처럼 방을 꽉 찬 블록으로 보이게 채움을 불투명하게 둡니다.
      await _controller.setAppearance(fillAlpha: 1, labels: false);
      final shownFloor = widget.floor;
      await _controller.showFloor(shownFloor);
      await _controller.setPartition(true);
      await _controller.zoom(Campus3DMapLayer.initialZoom);
      _ready = true;
      // 준비하는 사이에 층이 바뀌었으면 마지막 층으로 맞춥니다.
      if (mounted && widget.floor != shownFloor) _showFloor(widget.floor);
    } catch (error) {
      _fail('$error');
    }
  }

  void _onSpaceClick(String? spaceId) {
    if (spaceId == null) return;
    final group = groupBySpace(widget.markers)[spaceId];
    if (group == null) return;
    if (group.isCluster) {
      widget.onClusterTap?.call(group.markers);
    } else {
      widget.onBoothTap?.call(group.markers.single);
    }
  }

  /// 준비 전 오류는 화면이 빈 채로 남으므로 실패로 봅니다.
  /// 준비된 뒤 오류(층 전환 실패 등)는 지도가 이미 보이므로 기록만 합니다.
  void _onEngineError(String message) {
    if (_ready) {
      debugPrint('[Campus3DMapLayer] $message');
    } else {
      _fail(message);
    }
  }

  void _fail(String message) {
    debugPrint('[Campus3DMapLayer] 3D 지도 실패: $message');
    if (_failed || !mounted) return;
    _failed = true;
    widget.onFailed?.call(message);
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.canvas,
      child: FutureBuilder<String>(
        future: _mapJson,
        builder: (context, snapshot) {
          final mapJson = snapshot.data;
          if (mapJson == null) {
            if (snapshot.hasError) {
              // build 중에 부모 setState 를 부르지 않도록 프레임 뒤에 알립니다.
              final error = '${snapshot.error}';
              WidgetsBinding.instance.addPostFrameCallback((_) => _fail(error));
            }
            return const SizedBox.expand();
          }
          final groups = groupBySpace(widget.markers);
          return IndoorMap(
            mapJson: mapJson,
            controller: _controller,
            onReady: _onReady,
            onSpaceClick: _onSpaceClick,
            onError: _onEngineError,
            roomMarkerBuilder: (context, room, actions) {
              final group = groups[room.id];
              if (group == null) return null;
              return MapMarkerView(
                group: group,
                selectedBoothId: widget.selectedBoothId,
                onBoothTap: widget.onBoothTap,
                onClusterTap: widget.onClusterTap,
              );
            },
          );
        },
      ),
    );
  }
}
