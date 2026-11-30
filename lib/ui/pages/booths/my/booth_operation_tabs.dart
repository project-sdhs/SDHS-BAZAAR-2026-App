import 'package:flutter/material.dart';

import 'package:bazaar_app/core/theme/app_colors.dart';

/// 부스 운영 화면의 결제 번호 / 메뉴·품절 선택 탭.
class BoothOperationTabs extends StatelessWidget {
  const BoothOperationTabs({
    super.key,
    required this.selectedIndex,
    required this.onChanged,
  }) : assert(selectedIndex == 0 || selectedIndex == 1);

  // 0: 결제 번호, 1: 메뉴·품절
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        width: double.infinity,
        height: 48,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Android의 첫 프레임은 너비가 0일 수 있으므로 실제 크기를 받은 뒤 그립니다.
            if (constraints.maxWidth <= 4) {
              return const SizedBox.shrink();
            }

            // 390 너비 화면: 카드 358, 내부 350, 각 버튼 173, 사이 간격 4.
            final buttonWidth = (constraints.maxWidth - 4) / 2;

            return Stack(
              children: [
                Positioned.fill(
                  child: AnimatedAlign(
                    alignment: selectedIndex == 0
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOutCubic,
                    child: Container(
                      width: buttonWidth,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(child: _buildTabButton(title: '결제 번호', index: 0)),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _buildTabButton(title: '메뉴 · 품절', index: 1),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTabButton({required String title, required int index}) {
    final isSelected = selectedIndex == index;

    return Semantics(
      selected: isSelected,
      child: TextButton(
        onPressed: () {
          if (!isSelected) {
            onChanged(index);
          }
        },
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(0, 40),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: isSelected ? AppColors.foreground : AppColors.muted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          style: TextStyle(
            fontFamily: 'Pretendard',
            fontSize: 15,
            height: 22 / 15,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? AppColors.foreground : AppColors.muted,
          ),
          child: Text(title),
        ),
      ),
    );
  }
}
