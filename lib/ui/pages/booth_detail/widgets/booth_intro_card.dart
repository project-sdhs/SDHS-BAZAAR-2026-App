import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/booth_detail.dart';
import '../../../components/credit_amount/credit_amounts.dart';

/// 부스 소개 회색 카드 (제목 · 본문 · `·` 안내 목록).
///
/// 본문과 안내 문장 속 금액(`200크레딧`, `3000C`)은 숫자 + 코인 이미지로 보여 줍니다.
class BoothIntroCard extends StatelessWidget {
  const BoothIntroCard({super.key, required this.intro});

  final BoothIntro intro;

  @override
  Widget build(BuildContext context) {
    final textStyle = AppTypography.bodySmall.copyWith(
      fontSize: 15,
      height: 24 / 15,
      color: AppColors.body,
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            intro.title,
            style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.s8),
          AppCreditText(intro.body, style: textStyle),
          if (intro.notes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s8),
            for (final note in intro.notes)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('· ', style: textStyle),
                  Expanded(child: AppCreditText(note, style: textStyle)),
                ],
              ),
          ],
        ],
      ),
    );
  }
}
