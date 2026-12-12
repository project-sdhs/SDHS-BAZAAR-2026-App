import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// 부스 상세의 바로가기 탭. 탭을 누르면 그 영역으로 스크롤합니다.
enum BoothDetailTab {
  menu('메뉴'),
  intro('소개'),
  operators('운영진');

  const BoothDetailTab(this.label);

  final String label;
}

/// 스크롤해서 기본 정보가 가려지면 상단 바 아래에 고정되는 `메뉴 N · 소개 · 운영진` 탭.
class BoothDetailTabBar extends StatelessWidget {
  const BoothDetailTabBar({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelected,
    this.menuCount,
  });

  static const double height = 44;

  final List<BoothDetailTab> tabs;
  final BoothDetailTab selected;
  final ValueChanged<BoothDetailTab> onSelected;

  /// `메뉴 6` 처럼 메뉴 탭 옆에 붙는 개수
  final int? menuCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal - AppSpacing.s4,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final tab in tabs)
            _Tab(
              label: tab == BoothDetailTab.menu && menuCount != null
                  ? '${tab.label} $menuCount'
                  : tab.label,
              selected: tab == selected,
              onTap: () => onSelected(tab),
            ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8 + 2),
          child: IntrinsicWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: AppTypography.body.copyWith(
                        fontSize: 15,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected
                            ? AppColors.foreground
                            : AppColors.muted,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 2,
                  child: ColoredBox(
                    color: selected ? AppColors.foreground : Colors.transparent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
