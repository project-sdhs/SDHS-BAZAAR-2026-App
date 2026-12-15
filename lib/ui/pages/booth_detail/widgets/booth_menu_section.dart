import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/qr_pay.dart';
import '../../../components/credit_amount/credit_amounts.dart';

/// 메뉴 목록. 위에 `전체 N개` 와 `판매 중만` 거르기 버튼이 붙습니다.
class BoothMenuSection extends StatefulWidget {
  const BoothMenuSection({super.key, required this.menus, this.imageUrlOf});

  final List<PayMenu> menus;

  /// 서버 상대 경로 → 전체 주소. 없으면 사진 대신 아이콘을 보여 줍니다.
  final String? Function(String? path)? imageUrlOf;

  @override
  State<BoothMenuSection> createState() => _BoothMenuSectionState();
}

class _BoothMenuSectionState extends State<BoothMenuSection> {
  bool _onSaleOnly = false;

  @override
  Widget build(BuildContext context) {
    final menus = _onSaleOnly
        ? widget.menus.where((menu) => menu.onSale).toList()
        : widget.menus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _onSaleOnly ? '판매 중 ${menus.length}개' : '전체 ${menus.length}개',
                style: AppTypography.bodySmall.copyWith(
                  fontWeight: FontWeight.w500,
                  color: AppColors.muted,
                ),
              ),
            ),
            _OnSaleFilterButton(
              selected: _onSaleOnly,
              onTap: () => setState(() => _onSaleOnly = !_onSaleOnly),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        if (menus.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s24),
            child: Center(
              child: Text(
                _onSaleOnly ? '지금 판매 중인 메뉴가 없어요' : '등록된 메뉴가 없어요',
                style: AppTypography.bodySmall.copyWith(color: AppColors.muted),
              ),
            ),
          )
        else
          for (final menu in menus)
            BoothMenuRow(
              menu: menu,
              imageUrl: widget.imageUrlOf?.call(menu.imageUrl),
            ),
      ],
    );
  }
}

class _OnSaleFilterButton extends StatelessWidget {
  const _OnSaleFilterButton({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.body;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.r8),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s4,
            vertical: AppSpacing.s4,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: [
              Text(
                '판매 중만',
                style: AppTypography.bodySmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
              Icon(
                selected
                    ? Icons.check_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 메뉴 한 줄: 사진 · 이름 · 설명(품절이면 `품절`) · 가격.
class BoothMenuRow extends StatelessWidget {
  const BoothMenuRow({super.key, required this.menu, this.imageUrl});

  static const double thumbnailSize = 48;

  final PayMenu menu;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final soldOut = !menu.onSale;
    final caption = soldOut ? '품절' : menu.description;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        spacing: AppSpacing.s16,
        children: [
          Opacity(
            opacity: soldOut ? 0.4 : 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.r10),
              child: SizedBox.square(
                dimension: thumbnailSize,
                child: _MenuImage(imageUrl: imageUrl),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  menu.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: soldOut ? AppColors.muted : AppColors.foreground,
                  ),
                ),
                if (caption != null && caption.isNotEmpty)
                  Text(
                    caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ),
          AppCreditAmount(
            amount: menu.price,
            fontSize: 16,
            tone: soldOut ? CreditAmountTone.muted : CreditAmountTone.normal,
            soldOut: soldOut,
          ),
        ],
      ),
    );
  }
}

class _MenuImage extends StatelessWidget {
  const _MenuImage({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    const placeholder = ColoredBox(
      color: AppColors.surface,
      child: Center(
        child: Icon(Icons.restaurant_rounded, size: 22, color: AppColors.muted),
      ),
    );
    final url = imageUrl;
    if (url == null || url.isEmpty) return placeholder;
    return Image.network(
      url,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
  }
}
