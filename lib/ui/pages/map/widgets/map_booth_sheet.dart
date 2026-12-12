import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/booth.dart';
import '../../../../data/models/map_marker.dart';
import '../../../components/booth_view/booth_views.dart';

/// 지도 아래에 붙는 바텀시트: `이 구역 부스 N곳 · 거리순` + 부스 카드 가로 스크롤.
///
/// 카드의 이름 · 분류는 지도 마커(SRV-24)에서, 위치 · 최소 가격 · 사진은 부스 목록(SRV-21)에서
/// 가져와 부스 id 로 합칩니다. 부스 목록이 없으면 이름 · 분류만 보여 줍니다.
/// 손잡이 쪽을 아래로 끌면 카드를 접고, 위로 끌거나 누르면 다시 펼칩니다.
class MapBoothSheet extends StatefulWidget {
  const MapBoothSheet({
    super.key,
    required this.markers,
    this.booths = const {},
    this.selectedBoothId,
    this.imageUrlOf,
    this.onBoothTap,
  });

  /// 지금 지도에 보이는 부스 (검색 · 학년으로 거른 뒤)
  final List<MapMarker> markers;

  /// 부스 id → 부스 목록의 한 줄
  final Map<int, Booth> booths;

  /// 지도에서 고른 부스. 바뀌면 그 카드가 보이게 스크롤합니다.
  final int? selectedBoothId;

  /// 서버 상대 경로 → 전체 주소
  final String? Function(String? path)? imageUrlOf;
  final ValueChanged<MapMarker>? onBoothTap;

  static const double radius = 20;
  static const double handleAreaHeight = 20;
  static const double headerHeight = 44;
  static const double cardGap = 12;
  static const double bottomPadding = AppSpacing.s16;

  /// 접었을 때 높이 (손잡이 + 제목 줄)
  static const double collapsedHeight = handleAreaHeight + headerHeight;

  /// 펼쳤을 때 높이 (+ 카드 줄)
  static double get expandedHeight =>
      collapsedHeight + BoothViewSize.map.height + bottomPadding;

  /// 걸리는 시간이 짧은 순. 시간을 모르는 부스는 맨 뒤, 같으면 이름 순.
  static List<MapMarker> sortByDistance(List<MapMarker> markers) {
    int compare(MapMarker a, MapMarker b) {
      final aMinutes = a.walkMinutes, bMinutes = b.walkMinutes;
      if (aMinutes != bMinutes) {
        if (aMinutes == null) return 1;
        if (bMinutes == null) return -1;
        return aMinutes.compareTo(bMinutes);
      }
      return a.name.compareTo(b.name);
    }

    return [...markers]..sort(compare);
  }

  /// 카드 오른쪽 아래 글자. 1분이 안 되면 `도보 1분` 으로 적습니다.
  static String? walkLabel(int? minutes) =>
      minutes == null ? null : '도보 ${minutes < 1 ? 1 : minutes}분';

  @override
  State<MapBoothSheet> createState() => _MapBoothSheetState();
}

class _MapBoothSheetState extends State<MapBoothSheet> {
  static const Duration _duration = Duration(milliseconds: 220);

  final ScrollController _cards = ScrollController();
  bool _expanded = true;

  List<MapMarker> get _sorted => MapBoothSheet.sortByDistance(widget.markers);

  @override
  void didUpdateWidget(covariant MapBoothSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selected = widget.selectedBoothId;
    if (selected != null && selected != oldWidget.selectedBoothId) {
      if (!_expanded) setState(() => _expanded = true);
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(selected));
    }
  }

  @override
  void dispose() {
    _cards.dispose();
    super.dispose();
  }

  /// 고른 부스 카드가 왼쪽 여백에 맞춰 보이게 스크롤합니다.
  void _reveal(int boothId) {
    if (!mounted || !_cards.hasClients) return;
    final index = _sorted.indexWhere((marker) => marker.boothId == boothId);
    if (index < 0) return;
    final position = _cards.position;
    final offset = index * (BoothViewSize.map.width! + MapBoothSheet.cardGap);
    _cards.animateTo(
      offset.clamp(position.minScrollExtent, position.maxScrollExtent),
      duration: _duration,
      curve: Curves.easeOutCubic,
    );
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity > 0 && _expanded) setState(() => _expanded = false);
    if (velocity < 0 && !_expanded) setState(() => _expanded = true);
  }

  @override
  Widget build(BuildContext context) {
    final markers = _sorted;
    return AnimatedContainer(
      duration: _duration,
      curve: Curves.easeOutCubic,
      height: _expanded
          ? MapBoothSheet.expandedHeight
          : MapBoothSheet.collapsedHeight,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MapBoothSheet.radius),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SingleChildScrollView(
        // 높이가 줄어드는 동안 내용이 넘치지 않게 잘라 냅니다.
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragEnd: _onDragEnd,
              onTap: () => setState(() => _expanded = !_expanded),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(
                    height: MapBoothSheet.handleAreaHeight,
                    child: Center(child: _DragHandle()),
                  ),
                  _Header(count: markers.length),
                ],
              ),
            ),
            SizedBox(
              height: BoothViewSize.map.height,
              child: markers.isEmpty
                  ? Center(
                      child: Text(
                        '이 구역에는 표시할 부스가 없어요',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    )
                  : ListView.separated(
                      key: const ValueKey('MapBoothSheet.cards'),
                      controller: _cards,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenHorizontal,
                      ),
                      itemCount: markers.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: MapBoothSheet.cardGap),
                      itemBuilder: (context, index) => _card(markers[index]),
                    ),
            ),
            const SizedBox(height: MapBoothSheet.bottomPadding),
          ],
        ),
      ),
    );
  }

  Widget _card(MapMarker marker) {
    final booth = widget.booths[marker.boothId];
    final imageUrl = widget.imageUrlOf?.call(booth?.imageUrl);
    return BoothView(
      key: ValueKey('MapBoothSheet.card.${marker.boothId}'),
      name: marker.name,
      category: marker.category,
      locationLabel: booth?.locationLabel,
      minPrice: booth?.minPrice,
      trailingLabel: MapBoothSheet.walkLabel(marker.walkMinutes),
      size: BoothViewSize.map,
      thumbnail: imageUrl == null ? null : NetworkImage(imageUrl),
      onTap: widget.onBoothTap == null
          ? null
          : () => widget.onBoothTap!(marker),
    );
  }
}

class _DragHandle extends StatelessWidget {
  const _DragHandle();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 36,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MapBoothSheet.headerHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '이 구역 부스 $count곳',
                style: AppTypography.body.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.foreground,
                ),
              ),
            ),
            Text(
              '거리순',
              style: AppTypography.bodySmall.copyWith(
                fontWeight: FontWeight.w500,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
