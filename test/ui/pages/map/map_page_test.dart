import 'package:bazaar_app/core/theme/app_colors.dart';
import 'package:bazaar_app/core/theme/app_theme.dart';
import 'package:bazaar_app/data/models/booth.dart';
import 'package:bazaar_app/data/models/map_marker.dart';
import 'package:bazaar_app/ui/components/feedback/app_notice.dart';
import 'package:bazaar_app/ui/pages/map/map_page.dart';
import 'package:bazaar_app/ui/pages/map/map_projection.dart';
import 'package:bazaar_app/ui/pages/map/widgets/booth_marker.dart';
import 'package:bazaar_app/ui/pages/map/widgets/campus_map_layer.dart';
import 'package:bazaar_app/ui/pages/map/widgets/cluster_marker.dart';
import 'package:bazaar_app/ui/pages/map/widgets/map_cluster_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _viewport = Size(400, 800);

MapMarker _marker(
  int id,
  String name, {
  String category = '간식',
  int? grade = 2,
  double x = 0.5,
  double y = 0.5,
}) => MapMarker(
  boothId: id,
  name: name,
  category: category,
  type: grade == null ? BoothType.special : BoothType.normal,
  status: BoothStatus.open,
  grade: grade,
  floorId: 12,
  x: x,
  y: y,
);

final _markers = [
  _marker(23, '2-3 타코야끼'),
  _marker(31, '3-1 로제떡볶이', category: '분식', grade: 3, x: 0.2, y: 0.2),
  // 화면에서 겹치는 세 곳 → 클러스터 하나
  _marker(21, '2-1 와플', x: 0.80, y: 0.80),
  _marker(22, '2-2 레모네이드', category: '음료', x: 0.81, y: 0.80),
  _marker(41, '학생회 포토부스', category: '기타', grade: null, x: 0.80, y: 0.81),
];

Offset _point(MapMarker marker) => projectMapPoint(
  marker.x,
  marker.y,
  _viewport,
  aspectRatio: CampusMapLayer.defaultFloorAspectRatio,
);

Future<void> _pumpMap(
  WidgetTester tester, {
  List<MapMarker>? markers,
  int? selected,
}) async {
  tester.view.physicalSize = _viewport;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: MapPage(
        markers: markers ?? _markers,
        initialSelectedBoothId: selected,
        use3DMap: false,
      ),
    ),
  );
}

Finder _boothFinder(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(BoothMarker));

/// 지도 마커 안의 부스 이름. 같은 이름이 바텀시트 카드에도 나와서 범위를 마커로 좁힙니다.
Finder _markerText(String name) =>
    find.descendant(of: find.byType(BoothMarker), matching: find.text(name));

BoothMarker _booth(WidgetTester tester, String name) =>
    tester.widget(_boothFinder(name));

void main() {
  testWidgets('배경은 surface 색이다', (tester) async {
    await _pumpMap(tester);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, AppColors.surface);
  });

  testWidgets('처음 열면 선택된 부스가 없다', (tester) async {
    tester.view.physicalSize = _viewport;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MapPage(markers: _markers, use3DMap: false),
      ),
    );

    for (final marker in tester.widgetList<BoothMarker>(
      find.byType(BoothMarker),
    )) {
      expect(marker.selected, isFalse, reason: marker.name);
    }
  });

  testWidgets('더미 마커로도 열린다', (tester) async {
    tester.view.physicalSize = _viewport;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const MapPage(use3DMap: false)),
    );

    expect(find.byType(BoothMarker), findsWidgets);
  });

  testWidgets('겹치지 않는 부스는 마커, 겹치는 부스는 개수가 든 클러스터로 보인다', (tester) async {
    await _pumpMap(tester);

    expect(find.byType(BoothMarker), findsNWidgets(2));
    expect(_markerText('2-3 타코야끼'), findsOneWidget);
    expect(_markerText('3-1 로제떡볶이'), findsOneWidget);
    expect(find.byType(ClusterMarker), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('부스 마커 꼬리 끝이 층 지도 이미지 기준 위치에 온다', (tester) async {
    await _pumpMap(tester);

    final rect = tester.getRect(_boothFinder('3-1 로제떡볶이'));
    final point = _point(_markers[1]);
    expect(rect.bottomCenter.dx, closeTo(point.dx, 0.5));
    expect(rect.bottomCenter.dy, closeTo(point.dy, 0.5));
    expect(rect.height, BoothMarker.height + BoothMarker.tailSize.height);
  });

  testWidgets('클러스터는 묶인 부스들 위치 평균에 가운데가 온다', (tester) async {
    await _pumpMap(tester);

    final rect = tester.getRect(find.byType(ClusterMarker));
    final members = _markers.sublist(2).map(_point).toList();
    final center = members.reduce((a, b) => a + b) / members.length.toDouble();
    expect(rect.center.dx, closeTo(center.dx, 0.5));
    expect(rect.center.dy, closeTo(center.dy, 0.5));
    expect(rect.size, const Size.square(ClusterMarker.diameter));
  });

  testWidgets('부스가 많으면 클러스터가 가로로 늘어난다', (tester) async {
    await _pumpMap(
      tester,
      markers: [
        for (var i = 0; i < 120; i++) _marker(i, '부스 $i', x: 0.5, y: 0.5),
      ],
    );

    final rect = tester.getRect(find.byType(ClusterMarker));
    expect(find.text('120'), findsOneWidget);
    expect(rect.height, ClusterMarker.diameter);
    expect(rect.width, greaterThan(ClusterMarker.diameter));
  });

  testWidgets('부스 마커를 누르면 그 마커만 선택된다', (tester) async {
    await _pumpMap(tester, selected: 23);

    expect(_booth(tester, '2-3 타코야끼').selected, isTrue);
    expect(_booth(tester, '3-1 로제떡볶이').selected, isFalse);

    await tester.tap(_markerText('3-1 로제떡볶이'));
    await tester.pump();

    expect(_booth(tester, '2-3 타코야끼').selected, isFalse);
    expect(_booth(tester, '3-1 로제떡볶이').selected, isTrue);
  });

  testWidgets('선택된 마커만 카테고리 아이콘이 보이고 더 크다', (tester) async {
    await _pumpMap(tester, selected: 23);

    expect(find.byIcon(Icons.bakery_dining), findsOneWidget);
    expect(find.byIcon(Icons.ramen_dining), findsNothing);
    expect(
      tester.getRect(_boothFinder('2-3 타코야끼')).height,
      BoothMarker.selectedHeight + BoothMarker.selectedTailSize.height,
    );

    await tester.tap(_markerText('3-1 로제떡볶이'));
    await tester.pump();

    expect(find.byIcon(Icons.bakery_dining), findsNothing);
    expect(find.byIcon(Icons.ramen_dining), findsOneWidget);
  });

  testWidgets('클러스터를 누르면 그 자리 부스 목록이 뜨고, 고르면 그 부스가 선택된다', (tester) async {
    await _pumpMap(tester);

    await tester.tap(find.byType(ClusterMarker));
    await tester.pumpAndSettle();

    expect(find.byType(MapClusterSheet), findsOneWidget);
    expect(find.text('이 자리의 부스 3곳'), findsOneWidget);
    // 모르는 카테고리(기타)는 기본 아이콘
    expect(
      find.descendant(
        of: find.byType(MapClusterSheet),
        matching: find.byIcon(Icons.storefront),
      ),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(
        of: find.byType(MapClusterSheet),
        matching: find.text('2-2 레모네이드'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MapClusterSheet), findsNothing);
    // 선택된 부스는 클러스터에서 빠져 따로 보이고, 남은 둘이 클러스터가 된다
    expect(_booth(tester, '2-2 레모네이드').selected, isTrue);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('검색으로 클러스터 안 부스도 찾는다', (tester) async {
    await _pumpMap(tester);

    await tester.enterText(find.byType(TextField), '와플');
    await tester.pump();

    expect(find.byType(ClusterMarker), findsNothing);
    expect(find.byType(BoothMarker), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BoothMarker),
        matching: find.text('2-1 와플'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('3D 지도를 못 읽으면 2D 레이어와 안내 문구로 바꾼다', (tester) async {
    tester.view.physicalSize = _viewport;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MapPage(
          markers: _markers,
          use3DMap: true,
          mapAsset: 'assets/maps/missing.json',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CampusMapLayer), findsOneWidget);
    expect(
      find.widgetWithText(AppNotice, MapPage.fallbackMessage),
      findsOneWidget,
    );
    expect(_markerText('2-3 타코야끼'), findsOneWidget);
  });
}
