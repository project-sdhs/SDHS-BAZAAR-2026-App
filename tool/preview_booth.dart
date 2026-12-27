import 'package:bazaar_app/data/models/menu_draft.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_menu_editor_sheet.dart';
// UI 확인용 예시 화면입니다. 실제 서버 운영 화면은 BoothOperationPage를 사용합니다.
import 'package:flutter/material.dart';
import 'package:bazaar_app/data/models/booth_payment.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_payment_list.dart';
import 'package:bazaar_app/data/models/qr_pay.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_operation_menu_list.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_payment_search_bar.dart';

import 'package:bazaar_app/core/theme/app_theme.dart';
import 'package:bazaar_app/data/models/booth.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_operation_tabs.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_order_status_card.dart';

// 이 데이터는 미리보기 전용입니다. 운영 화면에는 서버 확정 결제 목록을 전달합니다.
final previewPaymentDate = DateTime.utc(2026, 12, 18, 3, 41);
final previewPayments = [
  _examplePayment(31, '이*원', 4800, [('타코야끼 8알', 1), ('타코야끼 4알', 1)]),
  _examplePayment(30, '박*현', 7000, [('치즈 타코야끼 6알', 2)]),
  _examplePayment(29, '김*연', 3300, [('타코야끼 4알', 1), ('사이다', 1)]),
  _examplePayment(28, '최*진', 3000, [('타코야끼 8알', 1)]),
  _examplePayment(27, '한*우', 3700, [('치즈 타코야끼 6알', 1), ('포장 용기', 1)]),
];

BoothPayment _examplePayment(
  int no,
  String buyerMasked,
  int total,
  List<(String, int)> menus,
) => BoothPayment(
  id: no,
  no: no,
  buyerMasked: buyerMasked,
  total: total,
  paidAt: previewPaymentDate.subtract(Duration(minutes: 31 - no)),
  itemsSummary: menus
      .map((menu) => menu.$2 == 1 ? menu.$1 : '${menu.$1} × ${menu.$2}')
      .join(' · '),
  items: [
    for (final menu in menus)
      BoothPaymentItem(name: menu.$1, quantity: menu.$2),
  ],
);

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
  int selectedTabIndex = 0;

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
  final _photos = <int, MenuPhoto>{};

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
    final saved = await BoothMenuEditorSheet.show(
      context,
      menu: menu,
      initialPhoto: menu == null ? null : _photos[menu.id],
      onSave: (draft) async {
        // 미리보기의 저장은 메모리에만 반영합니다. 실제 서버 요청이 아닙니다.
        final id = menu?.id ?? nextMenuId;
        if (draft.photo != null) _photos[id] = draft.photo!;
        return PayMenu(
          id: id,
          name: draft.name,
          description: draft.description,
          price: draft.price,
          onSale: draft.onSale,
          sortOrder: menu?.sortOrder ?? menus.length + 1,
          imageUrl: menu?.imageUrl,
        );
      },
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

  final _searchController = TextEditingController();
  int? _searchNo;
  String? _searchError;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search(String value) {
    setState(() {
      _searchNo = value.isEmpty ? null : int.tryParse(value);
      _searchError = value.isNotEmpty && (_searchNo == null || _searchNo! <= 0)
          ? '1 이상의 결제 번호를 입력해 주세요'
          : null;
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
                paymentCount: previewPayments.length,
                totalCredits: previewPayments.fold(
                  0,
                  (sum, payment) => sum + payment.total,
                ),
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
              if (selectedTabIndex == 0) ...[
                const SizedBox(height: 16),
                // 90 + 상태 카드 82 + 간격 15 + 탭 48 + 간격 16 = 검색바 위 251.
                BoothPaymentSearchBar(
                  controller: _searchController,
                  onChanged: _search,
                  onSubmitted: (_) => FocusScope.of(context).unfocus(),
                  errorText: _searchError,
                ),
                Expanded(
                  child: BoothPaymentList(
                    payments: _searchError != null
                        ? const []
                        : _searchNo == null
                        ? previewPayments
                        : previewPayments
                              .where((payment) => payment.no == _searchNo)
                              .toList(),
                    searchedNumber: _searchNo,
                    date: previewPaymentDate,
                  ),
                ),
              ],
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
            ],
          ),
        ),
      ),
    );
  }
}
