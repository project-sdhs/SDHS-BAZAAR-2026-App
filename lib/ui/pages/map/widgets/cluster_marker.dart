import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// 겹친 부스 개수가 들어간 원. 세 자리 이상이면 가로로 늘어납니다.
///
/// [selected] 는 묶음 안에 선택된 부스가 있을 때 (3D 지도는 방 하나에 마커 하나라
/// 선택한 부스를 따로 꺼낼 수 없어서 클러스터 색으로 보여 줍니다).
class ClusterMarker extends StatelessWidget {
  const ClusterMarker({
    super.key,
    required this.count,
    this.selected = false,
    this.onTap,
  });

  final int count;
  final bool selected;
  final VoidCallback? onTap;

  static const double diameter = 36;
  static const double borderWidth = 2;
  static const double horizontalPadding = 4;
  static const double fontSize = 14;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: '부스 $count곳',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: diameter,
          constraints: const BoxConstraints(minWidth: diameter),
          padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.foreground,
            borderRadius: BorderRadius.circular(diameter / 2),
            border: Border.all(color: AppColors.canvas, width: borderWidth),
          ),
          // widthFactor: 1 — 3D 지도는 마커에 화면 너비까지의 느슨한 제약을 주므로,
          // alignment 로 가운데 정렬하면 알약이 화면 끝까지 늘어납니다.
          child: Center(
            widthFactor: 1,
            child: Text(
              '$count',
              style: AppTypography.caption.copyWith(
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                color: AppColors.onPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
