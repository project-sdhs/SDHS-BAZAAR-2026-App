import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/qr_pay.dart';
import '../../../components/basic/app_toggle.dart';
import '../../../components/credit_amount/credit_amount.dart';
import '../../../components/feedback/feedback.dart';

/// 운영 메뉴 목록. 서버의 표시 순서를 유지하며 값은 부모 화면이 관리합니다.
/// 저장 콜백에서 서버 응답으로 목록을 갱신한 뒤 완료하세요.
/// 학생 앱·메뉴판의 다른 기기로 전파하는 동작은 서버 API/갱신 연결이 필요합니다.
class BoothOperationMenuList extends StatefulWidget {
  const BoothOperationMenuList({
    super.key,
    required this.menus,
    required this.onSaleChanged,
    this.onAddMenu,
    this.onEditMenu,
    this.imageUrlOf,
  });

  final List<PayMenu> menus;
  final Future<void> Function(int menuId, bool onSale) onSaleChanged;
  final Future<void> Function()? onAddMenu;
  final Future<void> Function(PayMenu menu)? onEditMenu;
  final String? Function(String? path)? imageUrlOf;

  @override
  State<BoothOperationMenuList> createState() => _BoothOperationMenuListState();
}

class _BoothOperationMenuListState extends State<BoothOperationMenuList> {
  final Set<int> _saving = {};
  bool _editing = false;

  Future<void> _changeSale(PayMenu menu, bool value) async {
    if (_editing || _saving.contains(menu.id)) return;
    final current = widget.menus.where((item) => item.id == menu.id);
    if (current.isEmpty || current.first.onSale == value) return;
    setState(() => _saving.add(menu.id));
    try {
      // 성공한 서버 응답으로 부모가 menus를 갱신합니다. 실패 시 기존 값 유지.
      await widget.onSaleChanged(menu.id, value);
    } catch (_) {
      if (mounted) {
        AppToast.show(
          context,
          message: '판매 상태를 바꾸지 못했어요. 다시 시도해 주세요.',
          type: AppToastType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _saving.remove(menu.id));
    }
  }

  Future<void> _openEditor([PayMenu? menu]) async {
    if (_editing || _saving.isNotEmpty) return;
    if (menu == null && widget.onAddMenu == null) return;
    if (menu != null && widget.onEditMenu == null) return;
    setState(() => _editing = true);
    try {
      if (menu == null) {
        await widget.onAddMenu!();
      } else {
        await widget.onEditMenu!(menu);
      }
    } catch (_) {
      if (mounted) {
        AppToast.show(
          context,
          message: '메뉴를 변경하지 못했어요. 다시 시도해 주세요.',
          type: AppToastType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _editing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.onEditMenu == null
                      ? '끄면 바로 품절이에요'
                      : '누르면 수정 · 끄면 바로 품절이에요',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.body,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                key: const ValueKey('booth-menu-add'),
                onPressed:
                    widget.onAddMenu == null || _editing || _saving.isNotEmpty
                    ? null
                    : () => _openEditor(),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: AppColors.weakBackground,
                  foregroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  textStyle: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('+ 메뉴 추가'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: ListView(
              key: const PageStorageKey('booth-operation-menus'),
              padding: EdgeInsets.zero,
              children: [
                if (widget.menus.isEmpty)
                  const AppEmptyState(
                    title: '등록된 메뉴가 없어요',
                    message: '메뉴를 추가해 판매를 시작해 보세요.',
                    icon: Icons.restaurant_menu,
                  ),
                for (final menu in widget.menus)
                  _MenuRow(
                    key: ValueKey('booth-menu-${menu.id}'),
                    menu: menu,
                    imageUrl: widget.imageUrlOf?.call(menu.imageUrl),
                    saving: _saving.contains(menu.id),
                    canEdit: widget.onEditMenu != null,
                    onEdit:
                        widget.onEditMenu == null ||
                            _editing ||
                            _saving.isNotEmpty
                        ? null
                        : () => _openEditor(menu),
                    onChanged: _editing || _saving.contains(menu.id)
                        ? null
                        : (value) => _changeSale(menu, value),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    super.key,
    required this.menu,
    required this.imageUrl,
    required this.saving,
    required this.canEdit,
    required this.onEdit,
    required this.onChanged,
  });

  final PayMenu menu;
  final String? imageUrl;
  final bool saving;
  final bool canEdit;
  final VoidCallback? onEdit;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final soldOut = !menu.onSale;
    final title = Row(
      children: [
        Flexible(
          child: Text(
            menu.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body.copyWith(
              fontSize: 17,
              height: 24 / 17,
              fontWeight: FontWeight.w600,
              color: soldOut ? AppColors.muted : AppColors.foreground,
            ),
          ),
        ),
        if (canEdit) ...[
          const SizedBox(width: 4),
          const Icon(Icons.edit_outlined, size: 14, color: AppColors.muted),
        ],
      ],
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        const SizedBox(height: 2),
        DefaultTextStyle.merge(
          style: const TextStyle(height: 22 / 15),
          child: AppCreditAmount(
            amount: menu.price,
            fontSize: 15,
            fontWeight: FontWeight.w400,
            color: soldOut ? AppColors.muted : AppColors.body,
            soldOut: soldOut,
          ),
        ),
      ],
    );
    final editableDetails = !canEdit
        ? details
        : Semantics(
            button: true,
            label: '${menu.name} 수정',
            child: InkWell(
              onTap: onEdit,
              borderRadius: BorderRadius.circular(8),
              child: details,
            ),
          );
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 47,
          child: Text(
            soldOut ? '품절' : '판매 중',
            style: AppTypography.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
              color: soldOut ? AppColors.danger : AppColors.body,
            ),
          ),
        ),
        const SizedBox(width: 14),
        SizedBox(
          width: 52,
          height: 48,
          child: AppToggle(
            value: menu.onSale,
            onChanged: onChanged,
            label: '${menu.name} 판매',
            inactiveTrackColor: AppColors.border,
          ),
        ),
      ],
    );
    final thumbnail = Stack(
      alignment: Alignment.center,
      children: [
        Opacity(
          opacity: soldOut ? 0.4 : 1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 48,
              height: 48,
              child: imageUrl == null
                  ? const _FallbackImage()
                  : Image.network(
                      imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const _FallbackImage(),
                    ),
            ),
          ),
        ),
        if (saving)
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              constraints.maxWidth < 280 ||
              MediaQuery.textScalerOf(context).scale(17) > 23;
          return Row(
            crossAxisAlignment: stacked
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              Semantics(
                button: canEdit,
                label: canEdit ? '${menu.name} 사진과 메뉴 수정' : '${menu.name} 사진',
                child: InkWell(
                  onTap: onEdit,
                  borderRadius: BorderRadius.circular(12),
                  child: thumbnail,
                ),
              ),
              const SizedBox(width: 14),
              if (stacked)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      editableDetails,
                      const SizedBox(height: 4),
                      controls,
                    ],
                  ),
                )
              else ...[
                Expanded(child: editableDetails),
                const SizedBox(width: 8),
                controls,
              ],
            ],
          );
        },
      ),
    );
  }
}

class _FallbackImage extends StatelessWidget {
  const _FallbackImage();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.surface,
    child: Icon(Icons.restaurant_outlined, color: AppColors.muted, size: 28),
  );
}
