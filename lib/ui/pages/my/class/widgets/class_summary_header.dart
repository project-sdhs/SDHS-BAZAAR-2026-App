import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../data/models/class_roster.dart';

/// 반 이름 · 확인 인원 안내 · 통계 3칸 (APP-67).
class ClassSummaryHeader extends StatelessWidget {
  const ClassSummaryHeader({
    super.key,
    required this.className,
    required this.summary,
  });

  final String className;
  final ClassSummary summary;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(className, style: AppTypography.h3),
          const SizedBox(height: AppSpacing.s6),
          Text(
            '${summary.total}명 중 ${summary.verified}명이 확인됐어요',
            style: AppTypography.body.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.s24),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s8,
              children: [
                _StatCard(label: '전체', value: summary.total),
                _StatCard(
                  label: '확인',
                  value: summary.verified,
                  color: AppColors.primary,
                ),
                _StatCard(label: '캐셔', value: summary.cashiers),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 회색 면 · 모서리 14 · 안쪽 16. 이름(14) 아래 6 띄우고 숫자(24 Bold, 줄 높이 30).
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    this.color = AppColors.foreground,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        label: '$label $value명',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.s16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.r14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            // 디자인: 이름과 숫자 사이 6
            spacing: AppSpacing.s6,
            children: [
              Text(
                label,
                style: AppTypography.bodySmall.copyWith(color: AppColors.muted),
              ),
              // 숫자가 길거나 글자를 키워도 칸을 넘지 않게 줄입니다.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '$value',
                  // 디자인: 24 Bold, 줄 높이 30
                  style: AppTypography.h3.copyWith(
                    color: color,
                    height: 30 / 24,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
