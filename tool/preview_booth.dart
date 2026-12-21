import 'package:flutter/material.dart';
import 'package:bazaar_app/data/models/booth_payment.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_payment_list.dart';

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
                Expanded(
                  child: BoothPaymentList(
                    payments: previewPayments,
                    date: previewPaymentDate,
                  ),
                ),
              ],
              // 메뉴·품절 내용은 별도 작업에서 연결합니다.
            ],
          ),
        ),
      ),
    );
  }
}
