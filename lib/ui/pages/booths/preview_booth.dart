import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'my/booth_operation_tabs.dart';
import 'my/booth_order_status_card.dart';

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
  BoothOrderStatus status = BoothOrderStatus.accepting;
  DateTime? pausedAt;

  // 미리보기용 운영 조건. 실제 운영 화면에서는 서버 값을 전달합니다.
  bool isClosed = false;
  bool isPublished = true;
  bool isWithinOperatingHours = true;

  // 탭 선택 상태를 화면에서 관리합니다.
  int selectedTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final startsAt = DateTime(today.year, today.month, today.day, 10);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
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
                  startsAt: startsAt,
                  isClosed: isClosed,
                  isPublished: isPublished,
                  isWithinOperatingHours: isWithinOperatingHours,
                  onStatusChanged: (nextStatus) async {
                    setState(() {
                      status = nextStatus;
                      pausedAt = nextStatus == BoothOrderStatus.paused
                          ? DateTime.now()
                          : null;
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
                // 결제 번호 / 메뉴·품절 탭별 내용은 여기에 추가합니다.
              ],
            ),
          ),
        ),
      ),
    );
  }
}
