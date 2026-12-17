import 'package:bazaar_app/core/theme/app_colors.dart';
import 'package:bazaar_app/core/theme/app_theme.dart';
import 'package:bazaar_app/data/models/map_floor.dart';
import 'package:bazaar_app/data/models/map_floor_index.dart';
import 'package:bazaar_app/ui/pages/map/widgets/map_floor_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

Future<List<MapFloor>> _pump(WidgetTester tester, MapFloor selected) async {
  final changes = <MapFloor>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Center(
          child: MapFloorSelector(selected: selected, onChanged: changes.add),
        ),
      ),
    ),
  );
  return changes;
}

Color? _background(WidgetTester tester, String label) {
  final box = tester.widget<Container>(
    find.ancestor(of: find.text(label), matching: find.byType(Container)).first,
  );
  return box.color;
}

void main() {
  testWidgets('네 층이 같은 높이로 세로로 놓이고 폭은 40 이다', (tester) async {
    await _pump(tester, MapFloor.floor2);

    expect(
      tester.getSize(find.byType(MapFloorSelector)),
      const Size(40, 44.0 * 4),
    );
    for (final floor in MapFloor.values) {
      expect(find.text(floor.label), findsOneWidget);
    }
  });

  testWidgets('선택된 층만 브랜드 색 배경에 흰 글자다', (tester) async {
    await _pump(tester, MapFloor.floor2);

    expect(_background(tester, '2F'), AppColors.primary);
    expect(
      tester.widget<Text>(find.text('2F')).style?.color,
      AppColors.onPrimary,
    );
    expect(_background(tester, '3F'), AppColors.canvas);
    expect(tester.widget<Text>(find.text('3F')).style?.color, AppColors.muted);
  });

  testWidgets('다른 층을 누르면 알리고, 지금 층을 누르면 알리지 않는다', (tester) async {
    final changes = await _pump(tester, MapFloor.floor2);

    await tester.tap(find.text('운동장'));
    await tester.tap(find.text('2F'));
    expect(changes, [MapFloor.playground]);
  });

  testWidgets('화면 낭독기 탭으로도 층이 바뀐다', (tester) async {
    final handle = tester.ensureSemantics();
    final changes = await _pump(tester, MapFloor.floor2);

    final node = tester.getSemantics(find.bySemanticsLabel('3F'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    tester.semantics.tap(find.semantics.byLabel('3F'));
    await tester.pump();
    expect(changes, [MapFloor.floor3]);
    handle.dispose();
  });

  test('위치 트리 층수 · 이름으로 화면 층을 찾는다', () {
    expect(MapFloor.ofLocation(level: 1, label: '본관 1층'), MapFloor.floor1);
    expect(MapFloor.ofLocation(level: 2), MapFloor.floor2);
    expect(MapFloor.ofLocation(level: 3, label: '신관 3층'), MapFloor.floor3);
    expect(MapFloor.ofLocation(level: 1, label: '운동장'), MapFloor.playground);
    expect(
      MapFloor.ofLocation(level: 1, label: '1층', buildingName: '운동장'),
      MapFloor.playground,
    );
    expect(MapFloor.ofLocation(level: 4, label: '옥상'), isNull);
    expect(MapFloor.ofLocation(level: null), isNull);
    expect(MapFloor.playground.mapFloorId, isNull);
  });

  test('명세 Floor 응답 그대로 서버 층 id 를 층수로 매핑한다', () {
    // openapi.yaml LocationTree 예시: 본관 1층(id 1, level 1) · 신관 2층(id 12, level 2).
    // 층에 name 은 없고 {id, level, label, mapImageUrl, widthM, heightM, zones} 만 온다.
    final index = MapFloorIndex.fromLocations([
      {
        'id': 1,
        'name': '본관',
        'floors': [_specFloor(1, 1, '본관 1층'), _specFloor(2, 2, '본관 2층')],
      },
      {
        'id': 2,
        'name': '신관',
        'floors': [
          _specFloor(11, 1, '신관 1층'),
          _specFloor(12, 2, '신관 2층'),
          _specFloor(99, 5, '신관 옥상'),
        ],
      },
      {
        'id': 3,
        'name': '운동장',
        'floors': [_specFloor(40, 1, '운동장')],
      },
    ]);
    expect(index.byFloorId, {
      1: MapFloor.floor1,
      2: MapFloor.floor2,
      11: MapFloor.floor1,
      12: MapFloor.floor2,
      40: MapFloor.playground,
    });
  });
}

/// 명세 `Floor` 한 개 (name 없음)
Map<String, Object?> _specFloor(int id, int level, String label) => {
  'id': id,
  'level': level,
  'label': label,
  'mapImageUrl': 'https://example.com/floors/$id.png',
  'widthM': 60.0,
  'heightM': 30.0,
  'zones': const <Object?>[],
};
