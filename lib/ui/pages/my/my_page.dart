import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/my_user.dart';
import '../../components/basic/basic.dart';
import 'widgets/my_profile.dart';
import 'widgets/my_wallet.dart';

class MyPage extends StatelessWidget {
  const MyPage({super.key, this.user = mockStudent});
  final MyUser user;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          children: [
            MyProfile(user: user),
            const SizedBox(height: AppSpacing.s24),
            const MyWallet(),
            const SizedBox(height: AppSpacing.s16),
            if (user.canOperate)
              for (final booth in user.operatingBooths)
                if (int.tryParse(booth['id'].toString()) case final int boothId
                    when boothId > 0)
                  AppListRow(
                    title: '부스 운영 · 결제 번호',
                    subtitle: booth['name'] as String?,
                    leading: const Icon(
                      Icons.receipt_long_outlined,
                      color: AppColors.body,
                    ),
                    onTap: () => context.push(
                      Routes.boothPayments(boothId),
                      extra: booth['name'],
                    ),
                  ),
            AppListRow(
              title: '거래 내역',
              subtitle: '충전 · 구매 기록',
              leading: const Icon(
                Icons.receipt_long_outlined,
                color: AppColors.body,
              ),
              onTap: () => context.push(Routes.transactions),
            ),
            AppListRow(
              title: '크레딧 충전',
              subtitle: '입금 계좌와 충전 상태 확인',
              leading: const Icon(
                Icons.account_balance_wallet_outlined,
                color: AppColors.body,
              ),
              onTap: () => context.push(Routes.credit),
            ),
          ],
        ),
      ),
    );
  }
}
