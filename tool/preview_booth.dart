import 'package:flutter/material.dart';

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
  int selectedTabIndex = 0;

  @override
  Widget build(BuildContext context) {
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
                // 결제 번호 / 메뉴·품절 탭별 내용은 여기에 추가합니다.
              ],
            ),
          ),
        ),
      ),
    );
  }
}
