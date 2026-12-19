import 'package:flutter/material.dart';
import 'package:bazaar_app/data/models/credit_transaction.dart';
import 'package:bazaar_app/data/models/payment.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_payment_list.dart';

import 'package:bazaar_app/core/theme/app_theme.dart';
import 'package:bazaar_app/data/models/booth.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_operation_tabs.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_order_status_card.dart';

// 이 데이터는 미리보기 전용입니다. 운영 화면에는 서버 확정 결제 목록을 전달합니다.
final previewPaymentDate = DateTime.utc(2026, 12, 18, 3, 41);
final previewPayments = [
  _examplePayment(31, '이재원', [('타코야끼 8알', 1, 3000), ('타코야끼 4알', 1, 1800)]),
  _examplePayment(30, '박하현', [('치즈 타코야끼 6알', 2, 3500)]),
  _examplePayment(29, '김서연', [('타코야끼 4알', 1, 1800), ('사이다', 1, 1500)]),
  _examplePayment(28, '최서진', [('타코야끼 8알', 1, 3000)]),
  _examplePayment(27, '한지우', [('치즈 타코야끼 6알', 1, 3500), ('포장 용기', 1, 200)]),
];

BoothPaymentListItem _examplePayment(
  int no,
  String name,
  List<(String, int, int)> menus,
) {
  return BoothPaymentListItem(
    id: no,
    no: no,
    status: TransactionStatus.completed,
    paidAt: previewPaymentDate.subtract(Duration(minutes: 31 - no)),
    payerName: name,
    total: menus.fold(0, (sum, menu) => sum + menu.$2 * menu.$3),
    items: [
      for (var i = 0; i < menus.length; i++)
        PaymentLine(
          menuId: i + 1,
          name: menus[i].$1,
          quantity: menus[i].$2,
          unitPrice: menus[i].$3,
          amount: menus[i].$2 * menus[i].$3,
        ),
    ],
  );
}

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
