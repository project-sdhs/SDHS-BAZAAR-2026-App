import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../components/markdown/app_markdown.dart';

/// 부스 소개 회색 카드. 서버가 주는 마크다운 소개 글을 그립니다.
///
/// 보통 `### 제목` · 본문 문단 · `- 안내` 목록으로 쓰고, 제목은 굵게, 목록은 `·` 로 보여 줍니다.
/// 본문 · 목록 속 금액(`200C`, `200크레딧`)은 숫자 + 코인 이미지로 보여 줍니다.
class BoothIntroCard extends StatelessWidget {
  const BoothIntroCard({super.key, required this.markdown, this.coin});

  final String markdown;

  /// 테스트 등에서 코인 이미지를 바꿀 때 씁니다.
  final Widget? coin;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r16),
      ),
      child: AppMarkdown(
        markdown,
        coin: coin,
        style: AppTypography.bodySmall.copyWith(
          fontSize: 15,
          height: 24 / 15,
          color: AppColors.body,
        ),
        headingStyle: AppTypography.body.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.foreground,
        ),
      ),
    );
  }
}
