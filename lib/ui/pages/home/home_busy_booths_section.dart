import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/seoul_time.dart';
import '../../components/booth_view/booth_views.dart';
import 'home_section_feedback.dart';

/// 카드 표시용 데이터
class HomeBusyBoothItem {
  const HomeBusyBoothItem({
    required this.boothId,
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

  final int boothId;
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
class HomeBusyBoothsSection extends StatelessWidget {
  const HomeBusyBoothsSection({
    super.key,
    required this.booths,
    this.referenceTime,
    this.statusMessage,
    this.onRetry,
  });

  final List<HomeBusyBoothItem> booths;
  final String? statusMessage;
  final VoidCallback? onRetry;

  /// 통계 응답의 기준 시각입니다. 없으면 시각 문구를 표시하지 않습니다.
  /// 기기의 현재 시각으로 대체하거나 시간 경과만으로 갱신하지 않습니다.
  final DateTime? referenceTime;

  @override
  Widget build(BuildContext context) {
    final booths = [...this.booths]..sort((a, b) => a.rank.compareTo(b.rank));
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
              if (referenceTime case final time?) ...[
                const SizedBox(width: AppSpacing.s8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    '${seoulHourMinute(time)} 기준',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        if (onRetry != null)
          HomeSectionFeedback(
            title: statusMessage ?? '인기 부스를 불러오지 못했어요',
            message: '네트워크 연결을 확인하고 다시 시도해 주세요.',
            onRetry: onRetry,
          )
        else if (statusMessage == null && booths.isEmpty)
          const HomeSectionFeedback(
            title: '아직 표시할 부스가 없어요',
            message: '결제가 발생하면 인기 부스가 표시돼요.',
          )
        else if (statusMessage != null)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenHorizontal,
            ),
            child: Text(
              statusMessage ?? '아직 표시할 부스가 없어요',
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
              spacing: 12,
              children: [
                for (final booth in booths)
                  BoothView(
                    onTap: () => context.push(
                      Routes.boothDetail(booth.boothId.toString()),
                    ),
                    name: booth.name,
                    category: booth.category,
                    locationLabel: booth.locationLabel,
                    minPrice: booth.minPrice,
                    trailingLabel: '주문 ${booth.paymentCount}',
                    rank: booth.rank,
                    size: BoothViewSize.home,
                    // 카드 높이 180 - 정보 띠 72 = 위에서 108.
                    infoPanelMinHeight: 72,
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
