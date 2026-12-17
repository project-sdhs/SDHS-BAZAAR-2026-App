import 'package:bazaar_app/ui/components/booth_view/booth_views.dart';
import 'package:bazaar_app/data/repositories/booth_repository.dart';
import 'package:bazaar_app/ui/pages/home/home_page.dart';
import 'package:provider/provider.dart';

import '../../../support/fake_booth_repository.dart';

import 'package:bazaar_app/ui/pages/home/home_busy_booths_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const booths = [
  HomeBusyBoothItem(
    boothId: 23,
    rank: 2,
    name: '타코야끼',
    category: '간식',
    paymentCount: 97,
    minPrice: 200,
  ),
  HomeBusyBoothItem(
    boothId: 7,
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
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/credit_coin.png',
      ),
      findsNWidgets(2),
    );
  });

  testWidgets('390 화면에서 좌우 16·카드 264x180·간격 12이고 가로로 스크롤한다', (tester) async {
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
    expect(second.left - first.right, 12);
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
    expect(
      find.descendant(
        of: find.byType(HomeBusyBoothsSection),
        matching: find.text('아직 표시할 부스가 없어요'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('큰 글자와 좁은 화면에서도 넘치지 않는다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(page(scale: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('데이터 기준 시각은 시간 경과로 바뀌지 않고 새 응답으로만 갱신된다', (tester) async {
    await tester.pumpWidget(page());
    await tester.pump(const Duration(minutes: 3));
    expect(find.text('12:37 기준'), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeBusyBoothsSection(
            booths: booths,
            referenceTime: DateTime.utc(2026, 12, 7, 4, 5),
          ),
        ),
      ),
    );
    expect(find.text('13:05 기준'), findsOneWidget);
    expect(find.text('12:37 기준'), findsNothing);
  });

  testWidgets('데이터 기준 시각이 없으면 현재 시각을 만들어 표시하지 않는다', (tester) async {
    for (final items in [booths, const <HomeBusyBoothItem>[]]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: HomeBusyBoothsSection(booths: items)),
        ),
      );
      await tester.pump(const Duration(minutes: 2));
      expect(find.textContaining(' 기준'), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('실제 홈은 새로고침과 시간 경과 후에도 예시 주문 수와 시각을 표시하지 않는다', (tester) async {
    var requests = 0;
    final repository = FakeBoothRepository(
      openCount: () async {
        requests++;
        return 0;
      },
    );
    addTearDown(repository.close);
    await tester.pumpWidget(
      Provider<BoothRepository>.value(
        value: repository,
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
    void expectEmptyStatistics() {
      expect(find.byType(BoothView), findsNothing);
      expect(
        find.descendant(
          of: find.byType(HomeBusyBoothsSection),
          matching: find.text('아직 표시할 부스가 없어요'),
        ),
        findsOneWidget,
      );
      expect(find.text('주문 128'), findsNothing);
      expect(find.text('주문 97'), findsNothing);
      expect(find.textContaining(' 기준'), findsNothing);
    }

    expectEmptyStatistics();
    await tester.drag(find.byType(ListView), const Offset(0, 350));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 2));
    expectEmptyStatistics();
    expect(requests, 2);
  });
}
