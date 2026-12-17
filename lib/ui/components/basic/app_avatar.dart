import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// 사진을 사용하지 않고 이름의 첫 글자를 표시하는 프로필 원.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.name,
    this.size = 52,
    this.highlighted = false,
    this.muted = false,
  });

  final String name;
  final double size;
  final bool highlighted;

  /// 글자를 흐리게 (예: 아직 확인되지 않은 사람)
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    return Semantics(
      label: name,
      image: true,
      child: ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: highlighted ? AppColors.weakBackground : AppColors.surface,
          ),
          child: trimmed.isEmpty
              ? Icon(
                  Icons.person_outline,
                  size: size / 2,
                  color: AppColors.muted,
                )
              : Text(
                  trimmed.characters.first,
                  style: AppTypography.body.copyWith(
                    fontSize: size * 20 / 52,
                    fontWeight: FontWeight.w700,
                    color: highlighted
                        ? AppColors.weakForeground
                        : muted
                        ? AppColors.muted
                        : AppColors.body,
                  ),
                ),
        ),
      ),
    );
  }
}
