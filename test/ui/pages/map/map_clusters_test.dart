import 'package:bazaar_app/data/models/booth.dart';
import 'package:bazaar_app/data/models/map_marker.dart';
import 'package:bazaar_app/ui/pages/map/map_clusters.dart';
import 'package:bazaar_app/ui/pages/map/map_projection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

MapMarker _marker(int id, {double x = 0, double y = 0, String? spaceId}) =>
    MapMarker(
      boothId: id,
      name: '부스 $id',
      category: '간식',
      type: BoothType.normal,
      status: BoothStatus.open,
      floorId: 12,
      x: x,
      y: y,
      spaceId: spaceId,
    );

/// 테스트에서는 x · y 를 바로 화면 px 로 씁니다.
Offset _identity(MapMarker marker) => Offset(marker.x, marker.y);

List<List<int>> _ids(List<(MarkerGroup, Offset)> groups) => [
  for (final (group, _) in groups) [for (final m in group.markers) m.boothId],
];

void main() {
  group('projectMapPoint', () {
    test('화면이 이미지보다 세로로 길면 위아래가 남고 가로를 꽉 채운다', () {
      const viewport = Size(400, 800);
      final image = floorImageRect(viewport, 2); // 400 × 200
      expect(image, const Rect.fromLTWH(0, 300, 400, 200));

      expect(
        projectMapPoint(0, 0, viewport, aspectRatio: 2),
        const Offset(0, 300),
      );
      expect(
        projectMapPoint(1, 1, viewport, aspectRatio: 2),
        const Offset(400, 500),
      );
      expect(
        projectMapPoint(0.5, 0.5, viewport, aspectRatio: 2),
        const Offset(200, 400),
      );
    });

    test('화면이 이미지보다 가로로 길면 좌우가 남고 세로를 꽉 채운다', () {
      const viewport = Size(800, 200);
      expect(
        floorImageRect(viewport, 2),
        const Rect.fromLTWH(200, 0, 400, 200),
      );
      expect(
        projectMapPoint(0.25, 1, viewport, aspectRatio: 2),
        const Offset(300, 200),
      );
    });
  });

  group('groupByDistance', () {
    test('반경 안에 있는 마커끼리 묶고 위치는 평균이다', () {
      final groups = groupByDistance(
        [
          _marker(1, x: 0, y: 0),
          _marker(2, x: 100, y: 0),
          _marker(3, x: 10, y: 0),
          _marker(4, x: 0, y: 20),
        ],
        _identity,
        radius: 48,
      );

      expect(_ids(groups), [
        [1, 3, 4],
        [2],
      ]);
      expect(groups[0].$1.isCluster, isTrue);
      expect(groups[0].$2.dx, closeTo(10 / 3, 1e-9));
      expect(groups[0].$2.dy, closeTo(20 / 3, 1e-9));
      expect(groups[1].$1.isCluster, isFalse);
      expect(groups[1].$2, const Offset(100, 0));
    });

    test('선택된 부스는 묶지 않고 맨 뒤(맨 위)에 따로 둔다', () {
      final groups = groupByDistance(
        [_marker(1), _marker(2), _marker(3)],
        _identity,
        radius: 48,
        selectedBoothId: 2,
      );

      expect(_ids(groups), [
        [1, 3],
        [2],
      ]);
    });

    test('마커가 없으면 묶음도 없다', () {
      expect(groupByDistance([], _identity, radius: 48), isEmpty);
    });
  });

  group('groupBySpace', () {
    test('같은 방 마커를 하나로 묶고 방이 없는 마커는 뺀다', () {
      final groups = groupBySpace([
        _marker(1, spaceId: 'hall'),
        _marker(2, spaceId: 'class1'),
        _marker(3, spaceId: 'hall'),
        _marker(4),
      ]);

      expect(groups.keys, unorderedEquals(['hall', 'class1']));
      expect(groups['hall']!.markers.map((m) => m.boothId), [1, 3]);
      expect(groups['hall']!.isCluster, isTrue);
      expect(groups['hall']!.contains(3), isTrue);
      expect(groups['hall']!.contains(2), isFalse);
      expect(groups['hall']!.contains(null), isFalse);
      expect(groups['class1']!.isCluster, isFalse);
    });
  });
}
