import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/booth_repository.dart';
import 'home_intro.dart';
import 'home_top_bar.dart';
import 'home_search_bar.dart';
import 'home_busy_booths_section.dart';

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

/// 홈 탭. 아래로 당기면 열린 부스 개수를 다시 불러옴
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<int> _openBoothCount;

  @override
  void initState() {
    super.initState();
    // 앱에서 제공하는 저장소를 사용하므로 테스트 응답도 주입
    _openBoothCount = context.read<BoothRepository>().openBoothCount();
  }

  Future<void> _refresh() async {
    final request = context.read<BoothRepository>().openBoothCount();
    setState(() {
      _openBoothCount = request;
    });
    try {
      await request;
    } catch (_) {
      // 오류 문구는 HomeIntro에서 표시하고 새로고침 표시는 종료
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // 상단바는 스크롤 영역 밖에 두어 항상 고정
            HomeTopBar(
              hasUnread: true,
              onNotificationPressed: () {
                // 알림 화면 연결은 별도 작업
              },
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  // 내용이 짧아도 아래로 당겨 재시도
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    HomeIntro(openBoothCount: _openBoothCount),
                    const HomeSearchBar(),
                    const HomeBusyBoothsSection(booths: _previewBusyBooths),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
