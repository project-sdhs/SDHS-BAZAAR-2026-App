import 'package:bazaar_app/core/theme/app_colors.dart';
import 'package:bazaar_app/core/theme/app_spacing.dart';
import 'package:bazaar_app/core/theme/app_theme.dart';
import 'package:bazaar_app/data/models/booth.dart';
import 'package:bazaar_app/data/models/map_marker.dart';
import 'package:bazaar_app/ui/pages/map/map_page.dart';
import 'package:bazaar_app/ui/pages/map/widgets/booth_marker.dart';
import 'package:bazaar_app/ui/pages/map/widgets/cluster_marker.dart';
import 'package:bazaar_app/ui/pages/map/widgets/map_search_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

MapMarker _marker(
  int id,
  String name, {
  required String category,
  required int grade,
  required double x,
  required double y,
}) => MapMarker(
  boothId: id,
  name: name,
  category: category,
  type: BoothType.normal,
  status: BoothStatus.open,
  grade: grade,
  floorId: 12,
  x: x,
  y: y,
);

final _markers = [
  _marker(23, '2-3 타코야끼', category: '간식', grade: 2, x: 0.5, y: 0.5),
  _marker(31, '3-1 로제떡볶이', category: '분식', grade: 3, x: 0.25, y: 0.4),
  // 화면에서 겹치는 두 곳 → 클러스터 하나
  _marker(11, '1-1 솜사탕', category: '간식', grade: 1, x: 0.75, y: 0.75),
  _marker(33, '3-3 츄러스', category: '간식', grade: 3, x: 0.76, y: 0.75),
];

Future<void> _pumpMap(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: MapPage(markers: _markers, use3DMap: false),
    ),
  );
}

Future<void> _search(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
}

void main() {
  testWidgets('지도 위쪽에 좌우 16 여백으로 놓인다', (tester) async {
    await _pumpMap(tester);

    final rect = tester.getRect(find.byType(MapSearchBar));
    expect(rect.left, AppSpacing.screenHorizontal);
    expect(rect.right, 390 - AppSpacing.screenHorizontal);
    expect(rect.top, MapPage.searchBarTop);
    expect(rect.height, MapSearchBar.height);
  });

  testWidgets('흰 배경 · 둥근 모서리 · 1px 테두리 · 안내 문구 · 검색 · 필터 아이콘', (tester) async {
    await _pumpMap(tester);

    final box = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(MapSearchBar),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = box.decoration! as BoxDecoration;
    expect(decoration.color, AppColors.canvas);
    expect(decoration.borderRadius, BorderRadius.circular(MapSearchBar.radius));
    expect(
      decoration.border,
      Border.all(color: AppColors.border, width: MapSearchBar.borderWidth),
    );
    expect(decoration.boxShadow, isNull);

    expect(find.text('지도에서 부스 검색'), findsOneWidget);
    expect(find.byIcon(Icons.search), findsOneWidget);
    expect(find.byIcon(Icons.tune), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsNothing);
  });

  testWidgets('검색어에 맞는 부스만 남는다', (tester) async {
    await _pumpMap(tester);

    await _search(tester, '타코');

    expect(find.byType(BoothMarker), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BoothMarker),
        matching: find.text('2-3 타코야끼'),
      ),
      findsOneWidget,
    );
    expect(find.byType(ClusterMarker), findsNothing);
  });

  testWidgets('클러스터 안에 있던 부스도 검색하면 따로 보인다', (tester) async {
    await _pumpMap(tester);

    await _search(tester, '솜사탕');

    expect(find.byType(ClusterMarker), findsNothing);
    expect(find.byType(BoothMarker), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BoothMarker),
        matching: find.text('1-1 솜사탕'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('맞는 부스가 없으면 마커가 하나도 없다', (tester) async {
    await _pumpMap(tester);

    await _search(tester, '없는부스');

    expect(find.byType(BoothMarker), findsNothing);
    expect(find.byType(ClusterMarker), findsNothing);
  });

  testWidgets('지우기 버튼을 누르면 검색어가 지워지고 마커가 다시 모두 보인다', (tester) async {
    await _pumpMap(tester);

    await _search(tester, '타코');
    expect(find.byIcon(Icons.cancel), findsOneWidget);

    await tester.tap(find.byTooltip('검색어 지우기'));
    await tester.pump();

    expect(find.byIcon(Icons.cancel), findsNothing);
    expect(find.byType(BoothMarker), findsNWidgets(2));
    expect(find.byType(ClusterMarker), findsOneWidget);
  });

  testWidgets('필터 버튼을 누르면 onFilterTap 이 불린다', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: MapSearchBar(onFilterTap: () => tapped++)),
      ),
    );

    await tester.tap(find.byTooltip('필터'));
    expect(tapped, 1);
  });
}
