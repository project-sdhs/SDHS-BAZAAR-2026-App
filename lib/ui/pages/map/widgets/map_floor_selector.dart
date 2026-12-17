import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/map_floor.dart';

/// 지도 오른쪽의 세로 층 선택 (3F · 2F · 1F · 운동장). 고른 층은 부모가 들고 있습니다.
class MapFloorSelector extends StatelessWidget {
  const MapFloorSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.floors = MapFloor.values,
  });

  static const double width = 40;
  static const double itemHeight = 44;
  static const double radius = AppRadius.r10;

  final MapFloor selected;
  final ValueChanged<MapFloor> onChanged;
  final List<MapFloor> floors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final floor in floors)
            _FloorItem(
              floor: floor,
              selected: floor == selected,
              onTap: () {
                if (floor != selected) onChanged(floor);
              },
            ),
        ],
      ),
    );
  }
}

class _FloorItem extends StatelessWidget {
  const _FloorItem({
    required this.floor,
    required this.selected,
    required this.onTap,
  });

  final MapFloor floor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // 운동장처럼 긴 이름은 폭 40 안에 들어가게 작게 씁니다.
    final fontSize = floor.label.length > 2 ? 11.0 : 14.0;
    return Semantics(
      button: true,
      selected: selected,
      label: floor.label,
      // 자식 GestureDetector 의 탭 의미를 지우므로, 화면 낭독기 탭도 같은 콜백을 실행하게 합니다.
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: MapFloorSelector.itemHeight,
          alignment: Alignment.center,
          color: selected ? AppColors.primary : AppColors.canvas,
          child: Text(
            floor.label,
            maxLines: 1,
            style: AppTypography.bodySmall.copyWith(
              fontSize: fontSize,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.onPrimary : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}
