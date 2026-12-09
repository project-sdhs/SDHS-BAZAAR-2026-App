import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/seoul_time.dart';
import '../../components/booth_view/booth_views.dart';

/// 카드 표시용 데이터
class HomeBusyBoothItem {
  const HomeBusyBoothItem({
    required this.rank,
    required this.name,
    required this.category,
    required this.paymentCount,
    this.locationLabel,
    this.minPrice,
    this.thumbnail,
    this.fallbackColor = AppColors.body,
  }) : assert(rank > 0),
       assert(paymentCount >= 0);

  final int rank;
  final String name;
  final String category;
  final int paymentCount;
  final String? locationLabel;
  final int? minPrice;
  final ImageProvider? thumbnail;
  final Color fallbackColor;
}

/// 홈의 인기 부스 카드 목록
class HomeBusyBoothsSection extends StatefulWidget {
  const HomeBusyBoothsSection({
    super.key,
    required this.booths,
    this.referenceTime,
  });

  final List<HomeBusyBoothItem> booths;

  // 현재 서울 시각을 표시
  final DateTime? referenceTime;

  @override
  State<HomeBusyBoothsSection> createState() => _HomeBusyBoothsSectionState();
}

class _HomeBusyBoothsSectionState extends State<HomeBusyBoothsSection>
    with WidgetsBindingObserver {
  Timer? _minuteTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _updateClock();
  }

  @override
  void didUpdateWidget(covariant HomeBusyBoothsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.referenceTime != widget.referenceTime) _updateClock();
  }

  void _updateClock() {
    _minuteTimer?.cancel();
    _now = DateTime.now();
    if (widget.referenceTime != null) return;
    // 다음 분이 시작될 때만 화면을 갱신
    final nextMinute = DateTime(
      _now.year,
      _now.month,
      _now.day,
      _now.hour,
      _now.minute + 1,
    );
    _minuteTimer = Timer(nextMinute.difference(_now), () {
      if (!mounted) return;
      setState(_updateClock);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(_updateClock);
  }

  @override
  void dispose() {
    _minuteTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final booths = [...widget.booths]..sort((a, b) => a.rank.compareTo(b.rank));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  '지금 붐비는 부스',
                  style: AppTypography.body.copyWith(
                    fontSize: 18,
                    height: 30 / 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.foreground,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '${seoulHourMinute(widget.referenceTime ?? _now)} 기준',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        if (booths.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenHorizontal,
            ),
            child: Text(
              '아직 표시할 부스가 없어요',
              style: AppTypography.bodySmall.copyWith(color: AppColors.muted),
            ),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenHorizontal,
            ),
            child: Row(
              spacing: AppSpacing.s8,
              children: [
                for (final booth in booths)
                  BoothView(
                    name: booth.name,
                    category: booth.category,
                    locationLabel: booth.locationLabel,
                    minPrice: booth.minPrice,
                    trailingLabel: '주문 ${booth.paymentCount}',
                    rank: booth.rank,
                    size: BoothViewSize.home,
                    // 카드 높이 180 - 정보 띠 72 = 위에서 108.
                    infoPanelMinHeight: 72,
                    showPriceCoin: false,
                    thumbnail: booth.thumbnail,
                    fallbackColor: booth.fallbackColor,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
