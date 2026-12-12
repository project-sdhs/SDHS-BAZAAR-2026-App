import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../state/credit_store.dart';
import '../../../components/basic/basic.dart';
import '../../../components/buttons/buttons.dart';
import '../../../components/credit_amount/credit_amounts.dart';

class MyWallet extends StatelessWidget {
  const MyWallet({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<CreditStore>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.r16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '보유 크레딧',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppColors.body,
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              if (store.hasBalance)
                AppCreditAmount(
                  amount: store.balance,
                  type: CreditAmountType.tile,
                )
              else if (store.isLoading)
                const AppSkeleton(width: 160, height: 40, radius: 8)
              else
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '잔액을 불러오지 못했어요',
                        style: AppTypography.body.copyWith(
                          color: AppColors.body,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '잔액 다시 불러오기',
                      icon: const Icon(Icons.refresh_rounded, size: 20),
                      color: AppColors.muted,
                      onPressed: store.refresh,
                    ),
                  ],
                ),
              const SizedBox(height: AppSpacing.s16),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      '충전하기',
                      icon: Icons.add,
                      size: AppButtonSize.large,
                      onPressed: () => context.push(Routes.credit),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: AppButton(
                      'QR 결제',
                      icon: Icons.qr_code_scanner,
                      size: AppButtonSize.large,
                      variant: AppButtonVariant.white,
                      onPressed: () => context.go(Routes.pay),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (store.credit != null)
                AppCreditAmount(
                  amount: store.used,
                  type: CreditAmountType.caption,
                  tone: CreditAmountTone.muted,
                  prefix: '이번 바자회에 ',
                  suffix: ' 썼어요',
                )
              else if (store.isLoading)
                const AppSkeleton(width: 220, height: 21, radius: 4)
              else
                Text(
                  '사용액을 불러오지 못했어요',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.muted,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
