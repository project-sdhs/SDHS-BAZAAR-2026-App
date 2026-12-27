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
/// 손잡이 · 제목 줄을 끌면 시트가 손가락을 따라 움직이고, 놓을 때 빠르게 튕겼으면 그 방향으로,
/// 아니면 끈 위치가 절반을 넘었는지로 접거나 펼칩니다. 누르면 접기 · 펼치기를 바꿉니다.
class MapBoothSheet extends StatefulWidget {
  const MapBoothSheet({
    super.key,
    required this.markers,
    this.booths = const {},
    this.selectedBoothId,
    this.selectionCount = 0,
    this.imageUrlOf,
    this.onBoothTap,
    this.onBoothFocused,
  });

  /// 지금 지도에 보이는 부스 (검색 · 학년으로 거른 뒤)
  final List<MapMarker> markers;

  /// 부스 id → 부스 목록의 한 줄
  final Map<int, Booth> booths;

  /// 지도에서 고른 부스. 처음 열 때와 고를 때마다 시트를 펼치고 그 카드가 보이게 스크롤합니다.
  final int? selectedBoothId;

  /// 부스를 고를 때마다 늘어나는 값. 같은 부스를 다시 골라도 펼치고 스크롤하는 데 씁니다.
  final int selectionCount;

  /// 서버 상대 경로 → 전체 주소
  final String? Function(String? path)? imageUrlOf;
  final ValueChanged<MapMarker>? onBoothTap;

  /// 카드 줄을 손으로 넘겨 멈췄을 때 맨 앞에 온 부스 (지도 마커 선택에 씁니다).
  /// 마커를 골라서 자동으로 스크롤될 때는 부르지 않습니다.
  final ValueChanged<MapMarker>? onBoothFocused;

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

  /// 빠르게 튕긴 것으로 보는 손 뗄 때 속도 (px/s). 이보다 느리면 끈 위치로 정합니다.
  static const double flingVelocity = 300;

  /// 거리([MapMarker.distanceM])가 가까운 순. 거리를 모르는 부스는 맨 뒤로 보내고,
  /// 거리가 같거나 모르는 부스끼리는 받은 순서(서버의 거리순)를 그대로 둡니다.
  /// 도보 분은 올림한 값이라 정렬에 쓰지 않습니다.
  static List<MapMarker> sortByDistance(List<MapMarker> markers) {
    final indexed = [for (var i = 0; i < markers.length; i++) (i, markers[i])];
    indexed.sort((a, b) {
      final aDistance = a.$2.distanceM, bDistance = b.$2.distanceM;
      if (aDistance != bDistance) {
        if (aDistance == null) return 1;
        if (bDistance == null) return -1;
        return aDistance.compareTo(bDistance);
      }
      return a.$1.compareTo(b.$1);
    });
    return [for (final (_, marker) in indexed) marker];
  }

  /// 손을 뗐을 때 펼칠지. [height] 는 놓은 순간의 시트 높이, [velocity] 는 아래가 + 인 속도.
  static bool shouldExpandAfterDrag({
    required double height,
    required double velocity,
  }) {
    if (velocity.abs() >= flingVelocity) return velocity < 0;
    return height >= (collapsedHeight + expandedHeight) / 2;
  }

  /// 카드 줄을 [offset] 만큼 넘겼을 때 맨 앞 카드의 순번.
  /// 끝까지 넘기면 마지막 카드는 왼쪽까지 못 오므로 마지막 순번으로 봅니다.
  static int focusedIndex({
    required double offset,
    required double maxScrollExtent,
    required int count,
  }) {
    if (maxScrollExtent > 0 && offset >= maxScrollExtent - 0.5) {
      return count - 1;
    }
    final index = (offset / (BoothViewSize.map.width! + cardGap)).round();
    return index.clamp(0, count - 1);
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

  /// 끄는 중인 시트 높이. 끌지 않을 때는 null.
  double? _dragHeight;

  /// 손으로 카드 줄을 넘기는 중인지. 자동 스크롤과 구분합니다.
  bool _userScrolling = false;

  /// 카드를 넘겨서 방금 알린 부스. 이 선택으로는 카드 줄을 다시 움직이지 않습니다.
  int? _focusedBoothId;

  List<MapMarker> get _sorted => MapBoothSheet.sortByDistance(widget.markers);

  double get _restingHeight =>
      _expanded ? MapBoothSheet.expandedHeight : MapBoothSheet.collapsedHeight;

  @override
  void initState() {
    super.initState();
    final selected = widget.selectedBoothId;
    // 카드 목록이 그려진 뒤에야 스크롤 위치를 정할 수 있습니다.
    if (selected != null) _revealAfterLayout(selected, animate: false);
  }

  @override
  void didUpdateWidget(covariant MapBoothSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selected = widget.selectedBoothId;
    final selectionRequested =
        selected != null &&
        (widget.selectionCount != oldWidget.selectionCount ||
            (selected != oldWidget.selectedBoothId &&
                selected != _focusedBoothId));
    if (!selectionRequested) {
      // 검색 · 학년으로 목록이 바뀌면 가장 가까운 부스부터 보이게 맨 앞으로 돌립니다.
      if (!_sameBooths(oldWidget.markers, widget.markers)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _cards.hasClients) _cards.jumpTo(0);
        });
      }
      return;
    }
    if (!_expanded || _dragHeight != null) {
      setState(() {
        _expanded = true;
        _dragHeight = null;
      });
    }
    _revealAfterLayout(selected);
  }

  static bool _sameBooths(List<MapMarker> a, List<MapMarker> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].boothId != b[i].boothId) return false;
    }
    return true;
  }

  void _revealAfterLayout(int boothId, {bool animate = true}) => WidgetsBinding
      .instance
      .addPostFrameCallback((_) => _reveal(boothId, animate: animate));

  @override
  void dispose() {
    _cards.dispose();
    super.dispose();
  }

  /// 고른 부스 카드가 왼쪽 여백에 맞춰 보이게 스크롤합니다.
  void _reveal(int boothId, {bool animate = true}) {
    if (!mounted || !_cards.hasClients) return;
    final index = _sorted.indexWhere((marker) => marker.boothId == boothId);
    if (index < 0) return;
    final position = _cards.position;
    final offset = (index * (BoothViewSize.map.width! + MapBoothSheet.cardGap))
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (!animate) return _cards.jumpTo(offset);
    _cards.animateTo(offset, duration: _duration, curve: Curves.easeOutCubic);
  }

  bool _onCardsScroll(ScrollNotification notification) {
    if (notification is ScrollStartNotification) {
      _userScrolling = notification.dragDetails != null;
    } else if (notification is ScrollEndNotification && _userScrolling) {
      _userScrolling = false;
      final markers = _sorted;
      if (markers.isEmpty) return false;
      final metrics = notification.metrics;
      final marker =
          markers[MapBoothSheet.focusedIndex(
            offset: metrics.pixels,
            maxScrollExtent: metrics.maxScrollExtent,
            count: markers.length,
          )];
      _focusedBoothId = marker.boothId;
      widget.onBoothFocused?.call(marker);
    }
    return false;
  }

  void _onDragStart(DragStartDetails details) =>
      setState(() => _dragHeight = _restingHeight);

  void _onDragUpdate(DragUpdateDetails details) {
    final height = _dragHeight;
    if (height == null) return;
    setState(() {
      _dragHeight = (height - details.delta.dy).clamp(
        MapBoothSheet.collapsedHeight,
        MapBoothSheet.expandedHeight,
      );
    });
  }

  void _onDragEnd(DragEndDetails details) {
    final height = _dragHeight ?? _restingHeight;
    setState(() {
      _expanded = MapBoothSheet.shouldExpandAfterDrag(
        height: height,
        velocity: details.primaryVelocity ?? 0,
      );
      _dragHeight = null;
    });
  }

  void _onDragCancel() {
    if (_dragHeight != null) setState(() => _dragHeight = null);
  }

  @override
  Widget build(BuildContext context) {
    final markers = _sorted;
    return AnimatedContainer(
      // 끄는 동안은 손가락을 바로 따라가고, 놓으면 접힘 · 펼침 높이로 움직입니다.
      duration: _dragHeight == null ? _duration : Duration.zero,
      curve: Curves.easeOutCubic,
      height: _dragHeight ?? _restingHeight,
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
              onVerticalDragStart: _onDragStart,
              onVerticalDragUpdate: _onDragUpdate,
              onVerticalDragEnd: _onDragEnd,
              onVerticalDragCancel: _onDragCancel,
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
                  : NotificationListener<ScrollNotification>(
                      onNotification: _onCardsScroll,
                      child: ListView.separated(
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
