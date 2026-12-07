import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// 이름이 들어간 말풍선 마커. 꼬리 끝이 부스 위치입니다.
///
/// 크기는 `지도` 화면 기준입니다. 그림자는 없습니다 (검색 바 · 칩과 같음).
class BoothMarker extends StatelessWidget {
  const BoothMarker({
    super.key,
    required this.name,
    required this.icon,
    this.selected = false,
    this.onTap,
  });

  final String name;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  static const double radius = AppRadius.r10;

  // 기본 마커
  static const double height = 34;
  static const double horizontalPadding = 12;
  static const double fontSize = 14;
  static const FontWeight fontWeight = FontWeight.w600;
  static const Size tailSize = Size(10, 7);

  // 선택 마커
  static const double selectedHeight = 40;
  static const double selectedHorizontalPadding = 14;
  static const double selectedFontSize = 15;
  static const FontWeight selectedFontWeight = FontWeight.w700;
  static const double iconSize = 18;
  static const double iconGap = AppSpacing.s8;
  static const Size selectedTailSize = Size(12, 8);

  @override
  Widget build(BuildContext context) {
    final background = selected ? AppColors.primary : AppColors.canvas;
    final foreground = selected ? AppColors.onPrimary : AppColors.foreground;

    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: selected ? selectedHeight : height,
              padding: EdgeInsets.symmetric(
                horizontal: selected
                    ? selectedHorizontalPadding
                    : horizontalPadding,
              ),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(radius),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: iconGap,
                children: [
                  if (selected) Icon(icon, size: iconSize, color: foreground),
                  Text(
                    name,
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: selected ? selectedFontSize : fontSize,
                      fontWeight: selected ? selectedFontWeight : fontWeight,
                      color: foreground,
                    ),
                  ),
                ],
              ),
            ),
            CustomPaint(
              size: selected ? selectedTailSize : tailSize,
              painter: _TailPainter(background),
            ),
          ],
        ),
      ),
    );
  }
}

class _TailPainter extends CustomPainter {
  const _TailPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TailPainter oldDelegate) => oldDelegate.color != color;
}
