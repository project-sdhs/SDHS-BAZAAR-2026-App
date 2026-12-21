// UI 확인용 예시 화면입니다. 실제 서버 운영 화면은 BoothOperationPage를 사용합니다.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:bazaar_app/core/theme/app_typography.dart';
import 'package:bazaar_app/data/models/qr_pay.dart';
import 'package:bazaar_app/ui/components/basic/app_toggle.dart';
import 'package:bazaar_app/ui/components/feedback/feedback.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_operation_menu_list.dart';

import 'package:bazaar_app/core/theme/app_theme.dart';
import 'package:bazaar_app/data/models/booth.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_operation_tabs.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_order_status_card.dart';

void main() {
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const BoothPreviewPage(),
    ),
  );
}

class BoothPreviewPage extends StatefulWidget {
  const BoothPreviewPage({super.key});

  @override
  State<BoothPreviewPage> createState() => _BoothPreviewPageState();
}

class _BoothPreviewPageState extends State<BoothPreviewPage> {
  BoothStatus status = BoothStatus.open;
  bool orderingPaused = false;
  DateTime? pausedAt;

  // 서버 응답을 흉내 낸 미리보기 전용 값입니다.
  final String openTime = '10:00';

  // 탭 선택 상태를 화면에서 관리합니다.
  int selectedTabIndex = 1;

  // 미리보기 전용 목록입니다. 실제 화면은 서버가 준 PayMenu 목록을 전달합니다.
  List<PayMenu> menus = const [
    PayMenu(id: 1, name: '타코야끼 8알', price: 3000, onSale: true, sortOrder: 1),
    PayMenu(id: 2, name: '타코야끼 4알', price: 1800, onSale: true, sortOrder: 2),
    PayMenu(id: 3, name: '치즈 타코야끼 6알', price: 3500, onSale: true, sortOrder: 3),
    PayMenu(id: 4, name: '라무네', price: 2000, onSale: false, sortOrder: 4),
    PayMenu(id: 5, name: '사이다', price: 1500, onSale: true, sortOrder: 5),
    PayMenu(id: 6, name: '포장 용기', price: 200, onSale: true, sortOrder: 6),
  ];
  int nextMenuId = 7;

  Future<void> _changeSale(int id, bool onSale) async {
    // 서버 저장을 흉내 냅니다. 다른 기기에 전파되는 실제 통신은 포함하지 않습니다.
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    setState(() {
      menus = [
        for (final menu in menus)
          menu.id == id
              ? PayMenu.fromJson({...menu.toJson(), 'onSale': onSale})
              : menu,
      ];
    });
  }

  Future<void> _editMenu([PayMenu? menu]) async {
    final saved = await AppBottomSheet.show<PayMenu>(
      context,
      builder: (_) => _PreviewMenuEditor(
        menu: menu,
        newId: nextMenuId,
        sortOrder: menus.length + 1,
      ),
    );
    if (!mounted || saved == null) return;
    setState(() {
      if (menu == null) {
        nextMenuId++;
        menus = [...menus, saved];
      } else {
        menus = [
          for (final item in menus)
            if (item.id == saved.id) saved else item,
        ];
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: 90),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BoothOrderStatusCard(
                status: status,
                paymentCount: 31,
                totalCredits: 93400,
                pausedAt: pausedAt,
                openTime: openTime,
                orderingPaused: orderingPaused,
                onStatusChanged: (paused) async {
                  setState(() {
                    // 실제 화면은 PATCH 응답의 orderingPaused·pausedAt으로 갱신합니다.
                    orderingPaused = paused;
                    pausedAt = paused ? DateTime.now().toUtc() : null;
                  });
                },
              ),
              // 기본 카드: 위 90 + 높이 82 + 간격 15 = 탭 위치 187.
              const SizedBox(height: 15),
              BoothOperationTabs(
                selectedIndex: selectedTabIndex,
                onChanged: (index) {
                  setState(() {
                    selectedTabIndex = index;
                  });
                },
              ),
              if (selectedTabIndex == 1) ...[
                const SizedBox(height: 16),
                Expanded(
                  child: BoothOperationMenuList(
                    menus: menus,
                    onSaleChanged: _changeSale,
                    onAddMenu: () => _editMenu(),
                    onEditMenu: _editMenu,
                  ),
                ),
              ],
              // 결제 번호 목록은 해당 작업이 합쳐지면 연결합니다.
            ],
          ),
        ),
      ),
    );
  }
}

/// 추가·수정 버튼을 직접 확인하기 위한 미리보기 전용 입력창입니다.
class _PreviewMenuEditor extends StatefulWidget {
  const _PreviewMenuEditor({
    required this.menu,
    required this.newId,
    required this.sortOrder,
  });
  final PayMenu? menu;
  final int newId;
  final int sortOrder;

  @override
  State<_PreviewMenuEditor> createState() => _PreviewMenuEditorState();
}

class _PreviewMenuEditorState extends State<_PreviewMenuEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.menu?.name ?? '');
  late final _price = TextEditingController(
    text: widget.menu?.price.toString() ?? '',
  );
  late bool _onSale = widget.menu?.onSale ?? true;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.of(context).pop(
      PayMenu(
        id: widget.menu?.id ?? widget.newId,
        name: _name.text.trim(),
        price: int.parse(_price.text),
        onSale: _onSale,
        sortOrder: widget.menu?.sortOrder ?? widget.sortOrder,
        imageUrl: widget.menu?.imageUrl,
        description: widget.menu?.description,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.menu == null ? '메뉴 추가' : '메뉴 수정',
                style: AppTypography.h4,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                maxLength: 30,
                decoration: const InputDecoration(labelText: '메뉴 이름'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? '메뉴 이름을 입력해 주세요'
                    : null,
              ),
              TextFormField(
                controller: _price,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: '가격 (크레딧)'),
                validator: (value) => int.tryParse(value ?? '') == null
                    ? '가격을 숫자로 입력해 주세요'
                    : null,
              ),
              Row(
                children: [
                  const Expanded(child: Text('판매 중')),
                  AppToggle(
                    value: _onSale,
                    onChanged: (value) => setState(() => _onSale = value),
                    label: '메뉴 판매 상태',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: _save, child: const Text('저장하기')),
            ],
          ),
        ),
      ),
    );
  }
}
