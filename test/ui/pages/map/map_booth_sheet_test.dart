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
  double? distanceM,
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
  distanceM: distanceM,
  walkMinutes: walkMinutes,
);

final _markers = [
  _marker(
    31,
    '3-1 로제떡볶이',
    distanceM: 140,
    walkMinutes: 3,
    grade: 3,
    x: 0.2,
    y: 0.2,
  ),
  _marker(23, '2-3 타코야끼', distanceM: 30, walkMinutes: 1, x: 0.5, y: 0.4),
  _marker(99, '위치 모름 부스', x: 0.8, y: 0.2),
  _marker(21, '2-1 와플', distanceM: 85, walkMinutes: 2, x: 0.8, y: 0.5),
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
  int? initialSelectedBoothId,
}) async {
  tester.view.physicalSize = _viewport;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: MapPage(
        markers: _markers,
        initialSelectedBoothId: initialSelectedBoothId,
        use3DMap: false,
        loadBooths: loadBooths ?? _loadBooths,
        imageUrlOf: (path) => null,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder get _sheet => find.byType(MapBoothSheet);

Finder _mapMarker(String name) =>
    find.descendant(of: find.byType(BoothMarker), matching: find.text(name));

/// 제목 줄을 [dy] 만큼 천천히 끌고, [pause] 동안 멈췄다가 놓습니다.
Future<void> _slowDrag(
  WidgetTester tester,
  double dy, {
  Duration pause = const Duration(milliseconds: 500),
}) async {
  final gesture = await tester.startGesture(
    tester.getCenter(find.textContaining('이 구역 부스')),
  );
  const steps = 10;
  for (var i = 0; i < steps; i++) {
    await gesture.moveBy(Offset(0, dy / steps));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pump(pause);
  await gesture.up();
  await tester.pumpAndSettle();
}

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

  testWidgets('카드는 지도용 크기(264×176)로 가로 스크롤되고 거리가 가까운 순이다', (tester) async {
    await _pumpMap(tester);

    final cards = find.descendant(of: _sheet, matching: find.byType(BoothView));
    expect(tester.getSize(cards.first), const Size(264, 176));
    expect(_cardNames(tester).take(2), ['2-3 타코야끼', '2-1 와플']);
    expect(_cardText('도보 1분'), findsOneWidget);

    final list = find.byKey(const ValueKey('MapBoothSheet.cards'));
    expect(tester.widget<ListView>(list).scrollDirection, Axis.horizontal);
    await tester.drag(list, const Offset(-600, 0));
    await tester.pumpAndSettle();
    // 거리를 모르는 부스는 맨 뒤, 도보 시간 글자도 없다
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

  testWidgets('스크롤한 뒤 학년으로 거르면 카드 줄을 맨 앞으로 돌린다', (tester) async {
    await _pumpMap(tester);

    final list = find.byKey(const ValueKey('MapBoothSheet.cards'));
    await tester.drag(list, const Offset(-600, 0));
    await tester.pumpAndSettle();

    await tester.tap(find.text('2학년'));
    await tester.pumpAndSettle();
    final first = find.byKey(const ValueKey('MapBoothSheet.card.23'));
    expect(first, findsOneWidget);
    expect(tester.getTopLeft(first).dx, 16);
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

  testWidgets('손잡이를 천천히 끌어 멈춘 뒤 놓아도 끈 위치에 맞게 접고 펼친다', (tester) async {
    await _pumpMap(tester);

    // 끄는 동안 시트가 손가락을 따라온다
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('이 구역 부스 4곳')),
    );
    await gesture.moveBy(const Offset(0, 20));
    await gesture.moveBy(const Offset(0, 60));
    await tester.pump();
    expect(tester.getSize(_sheet).height, MapBoothSheet.expandedHeight - 60);
    await gesture.up();
    await tester.pumpAndSettle();

    // 조금만 끌면 그대로 펼친 상태
    await _slowDrag(tester, 40);
    expect(tester.getSize(_sheet).height, MapBoothSheet.expandedHeight);

    // 절반 넘게 내려 끌고 멈췄다 놓으면 접힌다
    await _slowDrag(tester, 180);
    expect(tester.getSize(_sheet).height, MapBoothSheet.collapsedHeight);
    expect(tester.getRect(_sheet).bottom, _viewport.height);

    // 절반 넘게 올려 끌고 멈췄다 놓으면 펼쳐진다
    await _slowDrag(tester, -120);
    expect(tester.getSize(_sheet).height, MapBoothSheet.expandedHeight);
  });

  testWidgets('지도에서 부스를 고르면 그 카드가 보이게 스크롤한다', (tester) async {
    await _pumpMap(tester);

    final card = find.byKey(const ValueKey('MapBoothSheet.card.31'));
    expect(card, findsNothing);

    await tester.tap(_mapMarker('3-1 로제떡볶이'));
    await tester.pumpAndSettle();
    expect(card, findsOneWidget);
    expect(tester.getTopLeft(card).dx, 16);
  });

  int? selectedMarker(WidgetTester tester) {
    final selected = tester
        .widgetList<BoothMarker>(find.byType(BoothMarker))
        .where((marker) => marker.selected);
    if (selected.isEmpty) return null;
    final name = selected.single.name;
    return _markers.firstWhere((marker) => marker.name == name).boothId;
  }

  final cardList = find.byKey(const ValueKey('MapBoothSheet.cards'));

  /// 카드 줄을 [dx] 만큼 천천히 넘기고 멈춘 뒤 놓습니다 (튕겨 나가지 않게).
  Future<void> swipeCards(WidgetTester tester, double dx) async {
    final gesture = await tester.startGesture(tester.getCenter(cardList));
    await gesture.moveBy(Offset(dx.sign * 20, 0)); // 끌기 시작으로 인정되는 거리
    await gesture.moveBy(Offset(dx, 0));
    await tester.pump(const Duration(milliseconds: 500));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  testWidgets('카드 줄을 넘기면 맨 앞에 온 부스의 마커가 선택된다', (tester) async {
    await _pumpMap(tester);
    expect(selectedMarker(tester), isNull);

    // 카드 한 장(264 + 간격 12)만큼: 거리순 두 번째 부스
    await swipeCards(tester, -276);
    expect(selectedMarker(tester), 21);

    await swipeCards(tester, 276);
    expect(selectedMarker(tester), 23);
  });

  testWidgets('카드를 넘겨 고를 때는 카드 줄을 억지로 다시 맞추지 않는다', (tester) async {
    await _pumpMap(tester);

    await swipeCards(tester, -240);
    final card = find.byKey(const ValueKey('MapBoothSheet.card.21'));
    expect(selectedMarker(tester), 21);
    expect(tester.getTopLeft(card).dx, 16 + 276 - 240);
  });

  testWidgets('끝까지 넘기면 마지막 부스가 선택된다', (tester) async {
    await _pumpMap(tester);

    await swipeCards(tester, -2000);
    expect(selectedMarker(tester), 99);
  });

  testWidgets('마커를 골라 자동으로 스크롤될 때는 선택이 바뀌지 않는다', (tester) async {
    await _pumpMap(tester);

    // 거리순 마지막 카드는 왼쪽까지 못 오므로, 스크롤 위치로 다시 고르면 안 됩니다.
    await tester.tap(_mapMarker('위치 모름 부스'));
    await tester.pumpAndSettle();
    expect(selectedMarker(tester), 99);

    await tester.tap(_mapMarker('2-1 와플'));
    await tester.pumpAndSettle();
    expect(selectedMarker(tester), 21);
  });

  testWidgets('카드를 넘긴 뒤 그 마커를 누르면 카드를 왼쪽에 맞춰 준다', (tester) async {
    await _pumpMap(tester);

    await swipeCards(tester, -240);
    await tester.tap(_mapMarker('2-1 와플'));
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('MapBoothSheet.card.21'));
    expect(tester.getTopLeft(card).dx, 16);
  });

  test('넘긴 위치에 맞는 카드 순번', () {
    int index(double offset, {double max = 734}) => MapBoothSheet.focusedIndex(
      offset: offset,
      maxScrollExtent: max,
      count: 4,
    );

    expect(index(0), 0);
    expect(index(137), 0);
    expect(index(139), 1);
    expect(index(552), 2);
    expect(index(734), 3);
    expect(index(-30), 0);
    expect(index(0, max: 0), 0);
  });

  testWidgets('처음 선택한 부스가 있으면 그 카드가 보이게 열린다', (tester) async {
    await _pumpMap(tester, initialSelectedBoothId: 31);

    // 거리순 세 번째 카드라 스크롤하지 않으면 화면 밖에 있다
    final card = find.byKey(const ValueKey('MapBoothSheet.card.31'));
    expect(card, findsOneWidget);
    expect(tester.getTopLeft(card).dx, 16);
    expect(tester.getSize(_sheet).height, MapBoothSheet.expandedHeight);
  });

  testWidgets('시트를 접은 뒤 같은 마커를 다시 누르면 다시 펼치고 그 카드를 보여 준다', (tester) async {
    await _pumpMap(tester);

    final card = find.byKey(const ValueKey('MapBoothSheet.card.31'));
    await tester.tap(_mapMarker('3-1 로제떡볶이'));
    await tester.pumpAndSettle();

    // 접고 카드 줄도 처음으로 돌려 둔다
    final list = find.byKey(const ValueKey('MapBoothSheet.cards'));
    await tester.drag(list, const Offset(600, 0));
    await tester.pumpAndSettle();
    expect(card, findsNothing);
    await tester.tap(find.text('이 구역 부스 4곳'));
    await tester.pumpAndSettle();
    expect(tester.getSize(_sheet).height, MapBoothSheet.collapsedHeight);

    await tester.tap(_mapMarker('3-1 로제떡볶이'));
    await tester.pumpAndSettle();
    expect(tester.getSize(_sheet).height, MapBoothSheet.expandedHeight);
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

  test('도보 시간 글자', () {
    expect(MapBoothSheet.walkLabel(null), isNull);
    expect(MapBoothSheet.walkLabel(0), '도보 1분');
    expect(MapBoothSheet.walkLabel(5), '도보 5분');
  });

  group('거리순 정렬', () {
    List<int> ids(List<MapMarker> markers) => [
      for (final m in MapBoothSheet.sortByDistance(markers)) m.boothId,
    ];

    test('거리가 가까운 순, 거리를 모르면 맨 뒤', () {
      expect(ids(_markers), [23, 21, 31, 99]);
    });

    test('도보 분이 같아도 실제 거리로 정렬한다 (이름 순이 아님)', () {
      expect(
        ids([
          _marker(1, '가 먼 부스', distanceM: 60, walkMinutes: 1),
          _marker(2, '하 가까운 부스', distanceM: 10, walkMinutes: 1),
        ]),
        [2, 1],
      );
    });

    test('거리를 모르면 받은 순서(서버 순서)를 그대로 둔다', () {
      expect(ids([_marker(3, '다'), _marker(1, '가'), _marker(2, '나')]), [
        3,
        1,
        2,
      ]);
    });
  });

  group('끌어 놓은 뒤 펼칠지', () {
    final middle =
        (MapBoothSheet.collapsedHeight + MapBoothSheet.expandedHeight) / 2;

    test('느리면 높이가 절반을 넘었는지로 정한다', () {
      expect(
        MapBoothSheet.shouldExpandAfterDrag(height: middle + 1, velocity: 0),
        isTrue,
      );
      expect(
        MapBoothSheet.shouldExpandAfterDrag(height: middle - 1, velocity: 100),
        isFalse,
      );
    });

    test('빠르게 튕기면 높이와 상관없이 그 방향으로 간다', () {
      expect(
        MapBoothSheet.shouldExpandAfterDrag(
          height: MapBoothSheet.expandedHeight,
          velocity: 1000,
        ),
        isFalse,
      );
      expect(
        MapBoothSheet.shouldExpandAfterDrag(
          height: MapBoothSheet.collapsedHeight,
          velocity: -1000,
        ),
        isTrue,
      );
    });
  });
}
