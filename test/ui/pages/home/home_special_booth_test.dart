import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/ui/components/booth_view/booth_views.dart';
import 'package:bazaar_app/ui/pages/home/home_special_booth_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const items = [
  HomeSpecialBoothItem(
    boothId: 101,
    name: '학생회 굿즈샵',
    category: '굿즈',
    menuCount: 9,
    locationLabel: '본관 1층 로비',
    minPrice: 2000,
  ),
  HomeSpecialBoothItem(
    boothId: 102,
    name: '학부모회 커피트럭',
    category: '음료',
    menuCount: 5,
    locationLabel: '운동장',
    minPrice: 1500,
  ),
];

Widget section({List<HomeSpecialBoothItem> booths = items, double scale = 1}) =>
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(body: HomeSpecialBoothsSection(booths: booths)),
    );

void main() {
  testWidgets('특별 부스 카드·메뉴 수·코인과 16px 여백·12px 가로 간격을 표시한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(section());
    expect(find.text('선생님 특별 부스'), findsOneWidget);
    expect(tester.getRect(find.text('선생님 특별 부스')).left, 16);
    expect(tester.getRect(find.text('전체 보기')).right, 374);
    final cards = tester.widgetList<BoothView>(find.byType(BoothView)).toList();
    expect(cards.map((c) => c.rank), everyElement(isNull));
    expect(cards.first.trailingLabel, '메뉴 9개');
    expect(cards.first.minPrice, 2000);
    final first = tester.getRect(find.byType(BoothView).first);
    final second = tester.getRect(find.byType(BoothView).last);
    expect(first.left, 16);
    expect(first.size, const Size(264, 180));
    expect(second.left - first.right, 12);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName ==
                'assets/images/credit_coin.png',
      ),
      findsNWidgets(2),
    );
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(-250, 0),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(BoothView).last).right,
      closeTo(374, 0.1),
    );
  });

  testWidgets('카드 이미지 영역을 누르면 해당 ID의 상세로 이동한다', (tester) async {
    final router = GoRouter(
      initialLocation: Routes.home,
      routes: [
        GoRoute(
          path: Routes.home,
          builder: (_, state) =>
              const Scaffold(body: HomeSpecialBoothsSection(booths: items)),
        ),
        GoRoute(
          path: Routes.boothDetailPattern,
          builder: (_, state) =>
              Scaffold(body: Text('상세 ${state.pathParameters['boothId']}')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.byType(BoothView).first);
    await tester.tapAt(Offset(rect.center.dx, rect.top + 40));
    await tester.pumpAndSettle();
    expect(find.text('상세 101'), findsOneWidget);
    expect(router.canPop(), isTrue);
    router.pop();
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(-250, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('학부모회 커피트럭'));
    await tester.pumpAndSettle();
    expect(find.text('상세 102'), findsOneWidget);
  });

  testWidgets('전체 보기는 기존 부스 탭 경로로 이동한다', (tester) async {
    final router = GoRouter(
      initialLocation: Routes.home,
      routes: [
        GoRoute(
          path: Routes.home,
          builder: (_, state) =>
              const Scaffold(body: HomeSpecialBoothsSection(booths: items)),
        ),
        GoRoute(
          path: Routes.booths,
          builder: (_, state) => const Scaffold(body: Text('부스 목록')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('전체 보기'));
    await tester.pumpAndSettle();
    expect(find.text('부스 목록'), findsOneWidget);
    expect(router.canPop(), isFalse);
  });

  testWidgets('빈 목록에서는 예시 카드 없이 안내를 표시한다', (tester) async {
    await tester.pumpWidget(section(booths: []));
    expect(find.byType(BoothView), findsNothing);
    expect(find.text('아직 등록된 특별 부스가 없어요'), findsOneWidget);
  });

  testWidgets('320px 화면·큰 글자에서도 넘치지 않는다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(section(scale: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('가격·위치가 없으면 임의 값을 표시하지 않는다', (tester) async {
    await tester.pumpWidget(
      section(
        booths: const [
          HomeSpecialBoothItem(
            boothId: 103,
            name: '준비 부스',
            category: '굿즈',
            menuCount: 0,
          ),
        ],
      ),
    );
    final card = tester.widget<BoothView>(find.byType(BoothView));
    expect(card.minPrice, isNull);
    expect(card.locationLabel, isNull);
    expect(find.byType(Image), findsNothing);
    expect(find.text('메뉴 0개'), findsOneWidget);
  });
}
