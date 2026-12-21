import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../components/booth_view/booth_views.dart';
import 'home_section_feedback.dart';

class HomeSpecialBoothItem {
  const HomeSpecialBoothItem({
    required this.boothId,
    required this.name,
    required this.category,
    required this.menuCount,
    this.locationLabel,
    this.minPrice,
    this.thumbnail,
    this.fallbackColor = AppColors.body,
  }) : assert(boothId > 0),
       assert(menuCount >= 0);

  final int boothId;
  final String name;
  final String category;
  final int menuCount;
  final String? locationLabel;
  final int? minPrice;
  final ImageProvider? thumbnail;
  final Color fallbackColor;
}

class HomeSpecialBoothsSection extends StatelessWidget {
  const HomeSpecialBoothsSection({
    super.key,
    required this.booths,
    this.statusMessage,
    this.onRetry,
  });

  final List<HomeSpecialBoothItem> booths;
  final String? statusMessage;
  final VoidCallback? onRetry;

  static const _horizontalPadding = EdgeInsets.symmetric(
    horizontal: AppSpacing.screenHorizontal,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          // 버튼 안쪽 여백 6까지 포함해 글자 오른쪽을 화면 끝에서 16에 맞춥니다.
          padding: const EdgeInsets.only(
            left: AppSpacing.screenHorizontal,
            right: AppSpacing.screenHorizontal - AppSpacing.s6,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '선생님 특별 부스',
                  style: AppTypography.body.copyWith(
                    fontSize: 18,
                    height: 30 / 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.foreground,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.go(Routes.booths),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.muted,
                  textStyle: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  minimumSize: const Size(48, 30),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('전체 보기'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        if (onRetry != null)
          HomeSectionFeedback(
            title: statusMessage ?? '특별 부스를 불러오지 못했어요',
            message: '네트워크 연결을 확인하고 다시 시도해 주세요.',
            onRetry: onRetry,
          )
        else if (statusMessage == null && booths.isEmpty)
          const HomeSectionFeedback(
            title: '아직 등록된 특별 부스가 없어요',
            message: '특별 부스가 등록되면 여기에 표시돼요.',
          )
        else if (statusMessage != null)
          Padding(
            padding: _horizontalPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusMessage ?? '아직 등록된 특별 부스가 없어요',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.muted,
                  ),
                ),
                if (statusMessage != null && onRetry != null)
                  TextButton(onPressed: onRetry, child: const Text('다시 시도')),
              ],
            ),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: _horizontalPadding,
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
                    trailingLabel: '메뉴 ${booth.menuCount}개',
                    size: BoothViewSize.home,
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
