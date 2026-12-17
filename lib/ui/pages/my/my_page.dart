import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/my_user.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../components/basic/basic.dart';
import '../../components/feedback/feedback.dart';
import 'widgets/my_profile.dart';
import 'widgets/my_wallet.dart';

class MyPage extends StatelessWidget {
  const MyPage({super.key, this.user = mockStudent});
  final MyUser user;

  /// 확인을 받고 로그아웃한 뒤 로그인 화면으로 갑니다.
  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthRepository>();
    final confirmed = await AppDialog.show(
      context,
      title: '로그아웃할까요?',
      message: '다시 쓰려면 로그인해야 해요.',
      confirmLabel: '로그아웃',
    );
    if (confirmed != true) return;
    await auth.logout();
    if (context.mounted) context.go(Routes.login);
  }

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
            AppListRow(
              title: '로그아웃',
              leading: const Icon(Icons.logout_rounded, color: AppColors.body),
              onTap: () => _logout(context),
            ),
          ],
        ),
      ),
    );
  }
}
