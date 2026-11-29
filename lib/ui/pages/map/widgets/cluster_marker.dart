import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import 'map_marker_style.dart';

class ClusterMarker extends StatelessWidget {
  const ClusterMarker({super.key, required this.count, this.onTap});

  final int count;
  final VoidCallback? onTap;

  static const double diameter = 36;
  static const double borderWidth = 2;
  static const double horizontalPadding = 4;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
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
            color: AppColors.foreground,
            borderRadius: BorderRadius.circular(diameter / 2),
            border: Border.all(color: AppColors.canvas, width: borderWidth),
            boxShadow: MapMarkerStyle.shadow,
          ),
          // widthFactor: 1 — 3D 지도는 마커에 화면 너비까지의 느슨한 제약을 주므로,
          // alignment 로 가운데 정렬하면 알약이 화면 끝까지 늘어납니다.
          child: Center(
            widthFactor: 1,
            child: Text(
              '$count',
              style: AppTypography.caption.copyWith(
                fontSize: 13,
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
