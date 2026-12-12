import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/core/theme/app_theme.dart';
import 'package:bazaar_app/data/models/booth.dart';
import 'package:bazaar_app/data/models/map_marker.dart';
import 'package:bazaar_app/ui/components/booth_view/booth_views.dart';
import 'package:bazaar_app/ui/pages/map/map_page.dart';
import 'package:bazaar_app/ui/pages/map/widgets/booth_marker.dart';
import 'package:bazaar_app/ui/pages/map/widgets/map_booth_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _viewport = Size(400, 800);

MapMarker _marker(
  int id,
  String name, {
  int? walkMinutes,
  int? grade = 2,
  double x = 0.5,
  double y = 0.5,
}) => MapMarker(
  boothId: id,
  name: name,
  category: '간식',
  type: BoothType.normal,
  status: BoothStatus.open,
  grade: grade,
  floorId: 12,
  x: x,
  y: y,
  walkMinutes: walkMinutes,
);

final _markers = [
  _marker(31, '3-1 로제떡볶이', walkMinutes: 3, grade: 3, x: 0.2, y: 0.2),
  _marker(23, '2-3 타코야끼', walkMinutes: 1, x: 0.5, y: 0.4),
  _marker(99, '위치 모름 부스', x: 0.8, y: 0.2),
  _marker(21, '2-1 와플', walkMinutes: 2, x: 0.8, y: 0.5),
];

Booth _booth(int id, String name, {String? location, int? minPrice}) => Booth(
  id: id,
  name: name,
  category: '간식',
  type: BoothType.normal,
  status: BoothStatus.open,
  menuCount: 3,
  locationLabel: location,
  minPrice: minPrice,
);

Future<List<Booth>> _loadBooths() async => [
  _booth(23, '2-3 타코야끼', location: '신관 2층 복도', minPrice: 1000),
  _booth(21, '2-1 와플', location: '본관 1층 로비', minPrice: 2500),
];

Future<void> _pumpMap(
  WidgetTester tester, {
  Future<List<Booth>> Function()? loadBooths,
}) async {
  tester.view.physicalSize = _viewport;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: MapPage(
        markers: _markers,
        use3DMap: false,
        loadBooths: loadBooths ?? _loadBooths,
        imageUrlOf: (path) => null,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder get _sheet => find.byType(MapBoothSheet);

Finder _cardText(String text) =>
    find.descendant(of: _sheet, matching: find.text(text));

List<String> _cardNames(WidgetTester tester) => [
  for (final card in tester.widgetList<BoothView>(
    find.descendant(of: _sheet, matching: find.byType(BoothView)),
  ))
    card.name,
];

void main() {
  testWidgets('지도 맨 아래에 이 구역 부스 수와 거리순이 보인다', (tester) async {
    await _pumpMap(tester);

    expect(_sheet, findsOneWidget);
    expect(find.text('이 구역 부스 4곳'), findsOneWidget);
    expect(find.text('거리순'), findsOneWidget);
    final sheet = tester.getRect(_sheet);
    expect(sheet.bottom, _viewport.height);
    expect(sheet.width, _viewport.width);
    expect(sheet.height, MapBoothSheet.expandedHeight);
  });

  testWidgets('카드는 지도용 크기(264×176)로 가로 스크롤되고 도보 시간이 짧은 순이다', (tester) async {
    await _pumpMap(tester);

    final cards = find.descendant(of: _sheet, matching: find.byType(BoothView));
    expect(tester.getSize(cards.first), const Size(264, 176));
    expect(_cardNames(tester).take(2), ['2-3 타코야끼', '2-1 와플']);
    expect(_cardText('도보 1분'), findsOneWidget);

    final list = find.byKey(const ValueKey('MapBoothSheet.cards'));
    expect(tester.widget<ListView>(list).scrollDirection, Axis.horizontal);
    await tester.drag(list, const Offset(-600, 0));
    await tester.pumpAndSettle();
    // 도보 시간을 모르는 부스는 맨 뒤, 시간 글자도 없다
    expect(_cardNames(tester).last, '위치 모름 부스');
  });

  testWidgets('부스 목록의 위치 · 최소 가격을 카드에 합쳐 보여 준다', (tester) async {
    await _pumpMap(tester);

    expect(_cardText('신관 2층 복도'), findsOneWidget);
    final card = tester.widget<BoothView>(
      find.byKey(const ValueKey('MapBoothSheet.card.23')),
    );
    expect(card.minPrice, 1000);
    expect(card.locationLabel, '신관 2층 복도');
    expect(card.trailingLabel, '도보 1분');
  });

  testWidgets('부스 목록을 못 불러와도 이름 · 분류만으로 카드를 보여 준다', (tester) async {
    await _pumpMap(tester, loadBooths: () async => throw Exception('offline'));

    final card = tester.widget<BoothView>(
      find.byKey(const ValueKey('MapBoothSheet.card.23')),
    );
    expect(card.name, '2-3 타코야끼');
    expect(card.minPrice, isNull);
    expect(card.locationLabel, isNull);
  });

  testWidgets('검색 · 학년으로 거르면 부스 수와 카드도 같이 바뀐다', (tester) async {
    await _pumpMap(tester);

    await tester.tap(find.text('3학년'));
    await tester.pumpAndSettle();
    expect(find.text('이 구역 부스 1곳'), findsOneWidget);
    expect(_cardNames(tester), ['3-1 로제떡볶이']);

    await tester.enterText(find.byType(TextField), '없는부스');
    await tester.pumpAndSettle();
    expect(find.text('이 구역 부스 0곳'), findsOneWidget);
    expect(find.text('이 구역에는 표시할 부스가 없어요'), findsOneWidget);
  });

  testWidgets('손잡이를 아래로 끌면 카드를 접고, 위로 끌면 다시 펼친다', (tester) async {
    await _pumpMap(tester);

    final title = find.text('이 구역 부스 4곳');
    await tester.fling(title, const Offset(0, 200), 1000);
    await tester.pumpAndSettle();
    expect(tester.getSize(_sheet).height, MapBoothSheet.collapsedHeight);
    expect(tester.getRect(_sheet).bottom, _viewport.height);

    await tester.fling(title, const Offset(0, -200), 1000);
    await tester.pumpAndSettle();
    expect(tester.getSize(_sheet).height, MapBoothSheet.expandedHeight);
  });

  testWidgets('지도에서 부스를 고르면 그 카드가 보이게 스크롤한다', (tester) async {
    await _pumpMap(tester);

    final card = find.byKey(const ValueKey('MapBoothSheet.card.31'));
    expect(card, findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(BoothMarker),
        matching: find.text('3-1 로제떡볶이'),
      ),
    );
    await tester.pumpAndSettle();
    expect(card, findsOneWidget);
    expect(tester.getTopLeft(card).dx, 16);
  });

  testWidgets('카드를 누르면 그 부스 상세로 이동한다', (tester) async {
    tester.view.physicalSize = _viewport;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/map',
      routes: [
        GoRoute(
          path: '/map',
          builder: (context, state) => MapPage(
            markers: _markers,
            use3DMap: false,
            loadBooths: _loadBooths,
            imageUrlOf: (path) => null,
          ),
        ),
        GoRoute(
          path: Routes.boothDetailPattern,
          builder: (context, state) =>
              Text('detail ${state.pathParameters['boothId']}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('MapBoothSheet.card.23')));
    await tester.pumpAndSettle();
    expect(find.text('detail 23'), findsOneWidget);
  });

  test('도보 시간 글자와 정렬', () {
    expect(MapBoothSheet.walkLabel(null), isNull);
    expect(MapBoothSheet.walkLabel(0), '도보 1분');
    expect(MapBoothSheet.walkLabel(5), '도보 5분');
    expect(
      [for (final m in MapBoothSheet.sortByDistance(_markers)) m.boothId],
      [23, 21, 31, 99],
    );
  });
}
