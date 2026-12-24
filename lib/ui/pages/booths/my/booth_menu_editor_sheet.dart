import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/api/api_client.dart';
import '../../../../data/models/menu_draft.dart';
import '../../../../data/models/qr_pay.dart';
import '../../../components/basic/app_toggle.dart';
import '../../../components/buttons/app_button.dart';
import '../../../components/credit_amount/credit_amount.dart';
import '../../../components/feedback/app_bottom_sheet.dart';

/// 메뉴 편집은 입력값만 관리하고 서버 저장·이미지 업로드는 호출 화면에 맡깁니다.
class BoothMenuEditorSheet extends StatefulWidget {
  const BoothMenuEditorSheet({
    super.key,
    this.menu,
    this.imageUrl,
    this.initialPhoto,
    required this.onSave,
    this.onPickPhoto,
  });
  final PayMenu? menu;
  final MenuPhoto? initialPhoto;
  final String? imageUrl;
  final Future<PayMenu> Function(MenuDraft draft) onSave;
  final Future<MenuPhoto?> Function()? onPickPhoto;

  static Future<PayMenu?> show(
    BuildContext context, {
    PayMenu? menu,
    String? imageUrl,
    MenuPhoto? initialPhoto,
    required Future<PayMenu> Function(MenuDraft) onSave,
    Future<MenuPhoto?> Function()? onPickPhoto,
  }) => AppBottomSheet.show<PayMenu>(
    context,
    isDismissible: false,
    builder: (_) => BoothMenuEditorSheet(
      menu: menu,
      imageUrl: imageUrl,
      onSave: onSave,
      onPickPhoto: onPickPhoto,
      initialPhoto: initialPhoto,
    ),
  );

  @override
  State<BoothMenuEditorSheet> createState() => _BoothMenuEditorSheetState();
}

class _BoothMenuEditorSheetState extends State<BoothMenuEditorSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.menu?.name ?? '');
  late final _price = TextEditingController(
    text: widget.menu == null ? '' : AppCreditAmount.format(widget.menu!.price),
  );
  late final _description = TextEditingController(
    text: widget.menu?.description ?? '',
  );
  late bool _onSale = widget.menu?.onSale ?? true;
  bool _saving = false;
  bool _picking = false;
  late MenuPhoto? _photo = widget.initialPhoto;
  String? _error;
  bool get _busy => _saving || _picking;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<MenuPhoto?> _gallery() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
    );
    if (file == null) return null;
    if (await file.length() > MenuPhoto.maxBytes) {
      throw const FormatException('사진은 5MB 이하로 선택해 주세요.');
    }
    final photo = MenuPhoto(name: file.name, bytes: await file.readAsBytes());
    // 기기에서 고른 파일은 디코딩까지 확인한 뒤 폼으로 전달합니다.
    final codec = await ui.instantiateImageCodec(photo.bytes, targetWidth: 144);
    try {
      final frame = await codec.getNextFrame();
      frame.image.dispose();
    } finally {
      codec.dispose();
    }
    return photo;
  }

  Future<void> _pick() async {
    if (_busy) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final photo = await (widget.onPickPhoto ?? _gallery)();
      if (photo == null || !mounted) return;
      if (mounted) setState(() => _photo = photo);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is FormatException
              ? error.message
              : '사진을 불러오지 못했어요. 다른 사진으로 다시 시도해 주세요.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final description = _description.text.trim();
    try {
      final saved = await widget.onSave(
        MenuDraft(
          name: _name.text.trim(),
          price: int.parse(_price.text.replaceAll(',', '')),
          onSale: _onSale,
          description: description.isEmpty ? null : description,
          photo: _photo,
        ),
      );
      if (mounted) Navigator.of(context).pop(saved);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is MenuSaveException
              ? error.message
              : error is ApiException
              ? error.message
              : '저장하지 못했어요. 입력 내용은 유지되니 다시 시도해 주세요.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  TextStyle get _labelStyle => AppTypography.bodySmall.copyWith(
    color: AppColors.body,
    fontWeight: FontWeight.w600,
  );

  Widget _label(String title, {TextEditingController? counter, int? limit}) =>
      Row(
        children: [
          Expanded(child: Text(title, style: _labelStyle)),
          if (counter != null)
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: counter,
              builder: (_, value, _) => Text(
                '${value.text.characters.length}/$limit',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 13,
                  height: 20 / 13,
                  color: AppColors.body,
                ),
              ),
            ),
        ],
      );

  Widget _field({
    required String id,
    required String label,
    required TextEditingController controller,
    int? limit,
    bool price = false,
  }) => Semantics(
    label: label,
    child: TextFormField(
      key: ValueKey(id),
      controller: controller,
      enabled: !_busy,
      maxLength: limit,
      maxLengthEnforcement: MaxLengthEnforcement.enforced,
      keyboardType: price ? TextInputType.number : TextInputType.text,
      textInputAction: id == 'menu-description'
          ? TextInputAction.done
          : TextInputAction.next,
      inputFormatters: price
          ? [FilteringTextInputFormatter.digitsOnly, _CreditInputFormatter()]
          : null,
      style: AppTypography.body.copyWith(
        height: 22 / 16,
        color: AppColors.foreground,
        fontWeight: price ? FontWeight.w700 : FontWeight.w400,
      ),
      decoration: InputDecoration(
        counterText: '',
        filled: true,
        fillColor: AppColors.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 13,
        ),
        suffixIcon: price
            ? Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Image.asset(
                  'assets/images/credit_coin.png',
                  width: 16,
                  height: 16,
                ),
              )
            : null,
        suffixIconConstraints: price
            ? const BoxConstraints(
                minWidth: 32,
                maxWidth: 32,
                minHeight: 16,
                maxHeight: 16,
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
      ),
      validator: (value) {
        if (price) {
          final amount = int.tryParse((value ?? '').replaceAll(',', ''));
          if (amount == null || amount < 1 || amount > 100000) {
            return '가격은 1~100,000 크레딧으로 입력해 주세요.';
          }
        } else if (id == 'menu-name' &&
            (value == null || value.trim().isEmpty)) {
          return '메뉴 이름을 입력해 주세요.';
        }
        return null;
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    final fallback = const ColoredBox(
      color: AppColors.surface,
      child: Center(
        child: Icon(Icons.restaurant_menu, color: AppColors.muted, size: 32),
      ),
    );
    return PopScope(
      canPop: !_busy,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: const ValueKey('menu-editor-scroll'),
          padding: EdgeInsets.fromLTRB(
            20,
            13,
            20,
            16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.menu == null ? '메뉴 추가' : '메뉴 수정',
                        style: AppTypography.h4.copyWith(
                          fontSize: 20,
                          height: 30 / 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.foreground,
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(8, 0),
                      child: SizedBox.square(
                        dimension: 40,
                        child: IconButton(
                          tooltip: '닫기',
                          padding: EdgeInsets.zero,
                          onPressed: _busy
                              ? null
                              : () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close,
                            size: 24,
                            color: AppColors.body,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox.square(
                        key: const ValueKey('menu-photo'),
                        dimension: 72,
                        child: photo != null
                            ? Image.memory(
                                photo.bytes,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => fallback,
                              )
                            : widget.imageUrl != null
                            ? Image.network(
                                widget.imageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => fallback,
                              )
                            : fallback,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 7),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextButton.icon(
                              onPressed: _busy ? null : _pick,
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, 32),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                backgroundColor: AppColors.surface,
                                foregroundColor: AppColors.body,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                textStyle: AppTypography.bodySmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              icon: _picking
                                  ? const SizedBox.square(
                                      dimension: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.camera_alt_outlined,
                                      size: 16,
                                    ),
                              label: const Text('사진 바꾸기'),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'jpg · png · webp, 5MB까지',
                              style: AppTypography.bodySmall.copyWith(
                                fontSize: 13,
                                height: 20 / 13,
                                color: AppColors.body,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _label('메뉴 이름', counter: _name, limit: 30),
                const SizedBox(height: 8),
                _field(
                  id: 'menu-name',
                  label: '메뉴 이름',
                  controller: _name,
                  limit: 30,
                ),
                const SizedBox(height: 14),
                _label('가격 (크레딧)'),
                const SizedBox(height: 8),
                _field(
                  id: 'menu-price',
                  label: '가격 (크레딧)',
                  controller: _price,
                  price: true,
                ),
                const SizedBox(height: 14),
                _label('설명 · 선택', counter: _description, limit: 40),
                const SizedBox(height: 8),
                _field(
                  id: 'menu-description',
                  label: '설명 · 선택',
                  controller: _description,
                  limit: 40,
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '판매 중',
                            style: AppTypography.body.copyWith(
                              fontSize: 17,
                              height: 24 / 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.foreground,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '끄면 앱 · 메뉴판에 품절로 보여요',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.body,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppToggle(
                      value: _onSale,
                      onChanged: _busy
                          ? null
                          : (value) => setState(() => _onSale = value),
                      label: '메뉴 판매 상태',
                      inactiveTrackColor: AppColors.border,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.weakBackground,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.info_outline,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '가격을 바꾸면 새로 하는 결제부터 적용돼요.\n이미 끝난 결제는 그대로예요.',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.weakForeground,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                AppButton(
                  '저장하기',
                  onPressed: _save,
                  loading: _saving,
                  enabled: !_picking,
                  expand: true,
                  size: AppButtonSize.xlarge,
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    '메뉴 삭제 · 순서 바꾸기는 백오피스에서 해요',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: 13,
                      height: 20 / 13,
                      color: AppColors.body,
                    ),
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

class _CreditInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text;
    if (digits.isEmpty) return newValue;
    final amount = int.tryParse(digits);
    if (amount == null) return oldValue;
    final beforeCursor = digits
        .substring(0, newValue.selection.extentOffset.clamp(0, digits.length))
        .length;
    final text = AppCreditAmount.format(amount);
    final trailing = digits.length - beforeCursor;
    var offset = text.length;
    var remaining = trailing;
    while (offset > 0 && remaining > 0) {
      offset--;
      if (text[offset] != ',') remaining--;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
