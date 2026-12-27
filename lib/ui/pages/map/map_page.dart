import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/dummy/map_locations_dummy.dart';
import '../../../data/dummy/map_markers_dummy.dart';
import '../../../data/models/booth.dart';
import '../../../data/models/map_floor.dart';
import '../../../data/models/map_floor_index.dart';
import '../../../data/models/map_marker.dart';
import '../../../data/repositories/booth_repository.dart';
import '../../components/feedback/app_notice.dart';
import 'widgets/campus_3d_map_layer.dart';
import 'widgets/campus_map_layer.dart';
import 'widgets/map_booth_sheet.dart';
import 'widgets/map_cluster_sheet.dart';
import 'widgets/map_floor_selector.dart';
import 'widgets/map_grade_chips.dart';
import 'widgets/map_search_bar.dart';

class MapPage extends StatefulWidget {
  const MapPage({
    super.key,
    this.markers,
    this.floorIndex,
    this.initialSelectedBoothId,
    this.use3DMap,
    this.mapAsset = Campus3DMapLayer.defaultMapAsset,
    this.loadBooths,
    this.imageUrlOf,
  });

  /// null 이면 더미 마커를 씁니다 (서버 SRV-24 연동 전).
  final List<MapMarker>? markers;

  /// 서버 층 id → 화면 층. null 이면 더미 위치 트리를 씁니다 (서버 SRV-24 연동 전).
  final MapFloorIndex? floorIndex;

  /// 처음 선택할 부스. 지도 탭을 그냥 열 때는 null 이라 선택된 부스가 없습니다.
  final int? initialSelectedBoothId;

  /// null 이면 플랫폼이 지원할 때만 3D 지도를 씁니다. 위젯 테스트에서는 false 로 둡니다.
  final bool? use3DMap;

  /// 3D 지도 데이터 파일.
  final String mapAsset;

  /// 바텀시트 카드에 쓸 부스 목록 (위치 · 최소 가격 · 사진). 없으면 서버(`GET /booths`, SRV-21)에서 가져옵니다.
  /// 못 가져오면 카드에 이름 · 분류만 보여 줍니다.
  final Future<List<Booth>> Function()? loadBooths;

  /// 부스 사진의 서버 상대 경로 → 전체 주소. 없으면 [BoothRepository.imageUrl] 을 씁니다.
  final String? Function(String path)? imageUrlOf;

  static const double searchBarTop = AppSpacing.s8;
  static const double chipsTop = AppSpacing.s8;

  /// 학년 칩 아래에서 층 선택까지의 간격
  static const double floorSelectorTop = AppSpacing.s16;

  static const String fallbackMessage = '3D 지도를 불러오지 못해 부스 위치만 간단히 보여 드려요';

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  late int? _selectedBoothId = widget.initialSelectedBoothId;

  /// 부스를 고를 때마다 1씩 늘립니다. 같은 부스를 다시 골라도 바텀시트가 알 수 있게 넘깁니다.
  int _selectionCount = 0;
  String _query = '';
  int? _grade;

  /// 부스 id → 부스 목록의 한 줄. 불러오기 전 · 실패하면 비어 있습니다.
  Map<int, Booth> _booths = const {};

  /// 지금 보고 있는 층. 처음 선택할 부스가 있으면 그 부스의 층으로 엽니다.
  late MapFloor _floor = _initialFloor();

  /// 3D 지도가 실패하면 true. 이후로는 2D 레이어와 안내 문구를 보여 줍니다.
  bool _map3DFailed = false;

  List<MapMarker> get _markers => widget.markers ?? mapMarkersDummy;

  @override
  void initState() {
    super.initState();
    _loadBooths();
  }

  Future<void> _loadBooths() async {
    try {
      final load =
          widget.loadBooths ?? () => context.read<BoothRepository>().booths();
      final booths = await load();
      if (!mounted) return;
      setState(() => _booths = {for (final booth in booths) booth.id: booth});
    } catch (error) {
      // 카드는 마커 정보(이름 · 분류)만으로도 보여 줄 수 있어서 기록만 합니다.
      debugPrint('[MapPage] 부스 목록을 불러오지 못했어요: $error');
    }
  }

  String? _imageUrl(String? path) {
    if (path == null) return null;
    return (widget.imageUrlOf ?? context.read<BoothRepository>().imageUrl)(
      path,
    );
  }

  void _openBooth(MapMarker booth) =>
      context.push(Routes.boothDetail('${booth.boothId}'));

  MapFloorIndex get _floorIndex => widget.floorIndex ?? mapFloorIndexDummy;

  MapFloor _initialFloor() {
    final boothId = widget.initialSelectedBoothId;
    for (final marker in _markers) {
      if (marker.boothId == boothId) {
        return _floorIndex.floorOf(marker) ?? MapFloor.initial;
      }
    }
    return MapFloor.initial;
  }

  /// 고른 층 · 검색어 · 학년으로 거른 부스. 클러스터는 이 목록으로 레이어가 다시 계산합니다.
  List<MapMarker> get _visibleMarkers {
    final query = _query.trim();
    return [
      for (final marker in _markers)
        if (_floorIndex.contains(_floor, marker) &&
            marker.name.contains(query) &&
            (_grade == null || marker.grade == _grade))
          marker,
    ];
  }

  void _selectFloor(MapFloor floor) => setState(() => _floor = floor);

  void _selectBooth(MapMarker booth) => setState(() {
    _selectedBoothId = booth.boothId;
    _selectionCount++;
  });

  /// 카드 줄을 넘겨 고른 부스. 시트가 이미 그 카드를 보여 주므로 [_selectionCount] 는 그대로 둡니다.
  void _focusBooth(MapMarker booth) =>
      setState(() => _selectedBoothId = booth.boothId);

  Future<void> _showClusterBooths(List<MapMarker> booths) async {
    final booth = await MapClusterSheet.show(context, booths);
    if (booth != null && mounted) _selectBooth(booth);
  }

  void _on3DFailed(String _) {
    if (mounted) setState(() => _map3DFailed = true);
  }

  @override
  Widget build(BuildContext context) {
    // 운동장처럼 3D 지도에 없는 층은 2D 레이어로 보여 줍니다.
    final mapFloorId = _floor.mapFloorId;
    final use3DMap =
        (widget.use3DMap ?? Campus3DMapLayer.isSupported) &&
        !_map3DFailed &&
        mapFloorId != null;
    final markers = _visibleMarkers;
    return Scaffold(
      backgroundColor: AppColors.surface,
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (use3DMap)
            Campus3DMapLayer(
              markers: markers,
              selectedBoothId: _selectedBoothId,
              onBoothTap: _selectBooth,
              onClusterTap: _showClusterBooths,
              onFailed: _on3DFailed,
              mapAsset: widget.mapAsset,
              floor: mapFloorId,
            )
          else
            CampusMapLayer(
              markers: markers,
              selectedBoothId: _selectedBoothId,
              onBoothTap: _selectBooth,
              onClusterTap: _showClusterBooths,
            ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  MapPage.searchBarTop,
                  AppSpacing.screenHorizontal,
                  0,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: MapPage.chipsTop,
                  children: [
                    MapSearchBar(
                      onChanged: (value) => setState(() => _query = value),
                    ),
                    MapGradeChips(
                      selectedGrade: _grade,
                      onChanged: (grade) => setState(() => _grade = grade),
                    ),
                    if (_map3DFailed)
                      const AppNotice(
                        MapPage.fallbackMessage,
                        icon: Icons.info_outline,
                        tone: AppNoticeTone.neutral,
                      ),
                    Padding(
                      padding: const EdgeInsets.only(
                        top: MapPage.floorSelectorTop,
                      ),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: MapFloorSelector(
                          selected: _floor,
                          onChanged: _selectFloor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: MapBoothSheet(
              markers: markers,
              booths: _booths,
              selectedBoothId: _selectedBoothId,
              selectionCount: _selectionCount,
              imageUrlOf: _imageUrl,
              onBoothTap: _openBooth,
              onBoothFocused: _focusBooth,
            ),
          ),
        ],
      ),
    );
  }
}
