import 'package:flutter/material.dart';

import 'package:bazaar_app/core/theme/app_theme.dart';
import 'package:bazaar_app/core/theme/app_typography.dart';
import 'package:bazaar_app/ui/pages/home/home_busy_booths_section.dart';

// TODO: 서버 연동 전 화면 확인용 예시입니다. 실제 부스 순위·결제 통계가 아닙니다.
// 연동 시 서버 응답을 HomeBusyBoothItem 목록으로 변환해 전달합니다.
const _previewBusyBooths = [
  HomeBusyBoothItem(
    rank: 1,
    name: '3-1 로제떡볶이',
    category: '분식',
    locationLabel: '본관 1층 로비',
    minPrice: 1500,
    paymentCount: 128,
    fallbackColor: Color(0xFFC25B3F),
  ),
  HomeBusyBoothItem(
    rank: 2,
    name: '2-3 타코야끼',
    category: '간식',
    locationLabel: '신관 2층 복도',
    minPrice: 200,
    paymentCount: 97,
    fallbackColor: Color(0xFFD99A2B),
  ),
];

// 예시 목록과 고정 기준 시각은 이 미리보기에서만 사용합니다.
void main() {
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Scaffold(
        appBar: AppBar(title: const Text('홈 인기 부스 · 예시 데이터')),
        body: SingleChildScrollView(
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  '화면 확인용 예시입니다. 실제 통계가 아닙니다.',
                  style: AppTypography.bodySmall,
                ),
              ),
              HomeBusyBoothsSection(
                booths: _previewBusyBooths,
                referenceTime: DateTime.utc(2026, 12, 7, 3, 37),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
