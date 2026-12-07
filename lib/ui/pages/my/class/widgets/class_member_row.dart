import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../data/models/class_roster.dart';
import '../../../../components/basic/basic.dart';
import '../../../../components/buttons/buttons.dart';

/// 반 인원 한 줄 (APP-69): 첫 글자 원 · 이름 · `역할 · 학번` · 오른쪽 버튼.
///
/// 오른쪽에는 반장이면 `반장` 글자, 미확인이면 `학생 확인`, 확인된 학생이면
/// 캐셔 지정 · 해제 버튼이 옵니다. 캐셔 버튼은 [canManageCashier] 일 때만 보입니다.
class ClassMemberRow extends StatelessWidget {
  const ClassMemberRow({
    super.key,
    required this.member,
    required this.canManageCashier,
    required this.onVerify,
    required this.onAssignCashier,
    required this.onRemoveCashier,
    this.busy = false,
  });

  final ClassMember member;
  final bool canManageCashier;
  final VoidCallback onVerify;
  final VoidCallback onAssignCashier;
  final VoidCallback onRemoveCashier;

  /// 서버에 보내는 중이면 버튼을 누를 수 없습니다.
  final bool busy;

  bool get _isLeader => member.role == ClassRole.classLeader;

  String get _roleLabel =>
      !member.verified && !_isLeader ? '미확인' : member.role.label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
        vertical: 10,
      ),
      child: Row(
        spacing: AppSpacing.s16,
        children: [
          AppAvatar(
            name: member.name,
            size: 48,
            highlighted: _isLeader,
            muted: !member.verified && !_isLeader,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  member.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    fontSize: 17,
                    // 이름 · 설명 두 줄이 원(48) 안에 들어가게 (줄 높이 68)
                    height: 24 / 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.foreground,
                  ),
                ),
                Text(
                  '$_roleLabel · ${member.studentNo}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          ?_action(),
        ],
      ),
    );
  }

  Widget? _action() {
    if (_isLeader) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
        child: Text(
          '반장',
          style: AppTypography.bodySmall.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
          ),
        ),
      );
    }
    if (!member.verified) {
      return _button('학생 확인', AppButtonVariant.fillPrimary, onVerify);
    }
    if (!canManageCashier) return null;
    return member.role == ClassRole.cashier
        ? _button('캐셔 해제', AppButtonVariant.light, onRemoveCashier)
        : _button('캐셔 지정', AppButtonVariant.weakPrimary, onAssignCashier);
  }

  Widget _button(String label, AppButtonVariant variant, VoidCallback onTap) =>
      AppButton(
        label,
        size: AppButtonSize.medium,
        variant: variant,
        onPressed: busy ? null : onTap,
      );
}
