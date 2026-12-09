import 'package:bazaar_app/ui/components/booth_view/booth_views.dart';
import 'package:bazaar_app/ui/pages/home/home_busy_booths_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const booths = [
  HomeBusyBoothItem(
    rank: 2,
    name: '타코야끼',
    category: '간식',
    paymentCount: 97,
    minPrice: 200,
  ),
  HomeBusyBoothItem(
    rank: 1,
    name: '로제떡볶이',
    category: '분식',
    paymentCount: 128,
    minPrice: 1500,
    locationLabel: '본관 1층 로비',
  ),
];

Widget page({List<HomeBusyBoothItem> items = booths, double scale = 1}) =>
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: HomeBusyBoothsSection(
          booths: items,
          referenceTime: DateTime.utc(2026, 12, 7, 3, 37),
        ),
      ),
    );

void main() {
  testWidgets('제목·서울 기준 시각·순위와 서버 교체용 카드 값을 표시한다', (tester) async {
    await tester.pumpWidget(page());
    expect(find.text('지금 붐비는 부스'), findsOneWidget);
    expect(find.text('12:37 기준'), findsOneWidget);
    final cards = tester.widgetList<BoothView>(find.byType(BoothView)).toList();
    expect(cards.map((b) => b.rank), [1, 2]);
    expect(cards.first.name, '로제떡볶이');
    expect(cards.first.minPrice, 1500);
    expect(cards.first.trailingLabel, '주문 128');
    expect(cards.first.locationLabel, '본관 1층 로비');
  });

  testWidgets('390 화면에서 좌우 16·카드 264x180·간격 8이고 가로로 스크롤한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(page());
    final title = tester.getRect(find.text('지금 붐비는 부스'));
    final first = tester.getRect(find.byType(BoothView).first);
    final second = tester.getRect(find.byType(BoothView).last);
    final time = tester.getRect(find.text('12:37 기준'));
    expect(title.left, 16);
    expect(time.right, 374);
    expect(time.top - title.top, 6);
    expect(first.top - title.bottom, 8);
    expect(first.left, 16);
    expect(first.size, const Size(264, 180));
    final panel = tester.getRect(
      find
          .ancestor(of: find.text('로제떡볶이'), matching: find.byType(ColoredBox))
          .first,
    );
    expect(panel.top - first.top, 108);
    expect(panel.height, 72);
    expect(second.left - first.right, 8);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(-250, 0),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(BoothView).last).right,
      closeTo(374, 0.1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('빈 목록이면 예시 숫자 대신 안내를 표시한다', (tester) async {
    await tester.pumpWidget(page(items: []));
    expect(find.byType(BoothView), findsNothing);
    expect(find.text('아직 표시할 부스가 없어요'), findsOneWidget);
  });

  testWidgets('큰 글자와 좁은 화면에서도 넘치지 않는다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(page(scale: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('현재 시각 모드를 열고 닫아도 타이머가 정리된다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: HomeBusyBoothsSection(booths: booths)),
      ),
    );
    expect(find.textContaining(' 기준'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });
}
