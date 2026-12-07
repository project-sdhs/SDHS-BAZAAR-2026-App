import 'package:bazaar_app/data/dummy/map_markers_dummy.dart';
import 'package:bazaar_app/data/models/booth.dart';
import 'package:bazaar_app/data/models/map_marker.dart';
import 'package:bazaar_app/ui/components/basic/booth_category_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('GET /booths/map 마커 JSON 을 읽는다', () {
    final marker = MapMarker.fromJson(const {
      'boothId': 23,
      'name': '2-3 타코야끼',
      'category': '간식',
      'type': 'normal',
      'status': 'open',
      'grade': 2,
      'floorId': 12,
      'x': 0.42,
      'y': 1,
    });

    expect(marker.boothId, 23);
    expect(marker.name, '2-3 타코야끼');
    expect(marker.category, '간식');
    expect(marker.type, BoothType.normal);
    expect(marker.status, BoothStatus.open);
    expect(marker.grade, 2);
    expect(marker.floorId, 12);
    expect(marker.x, 0.42);
    expect(marker.y, 1.0);
    expect(marker.spaceId, isNull);
  });

  test('특별 부스는 학년이 없다', () {
    final marker = MapMarker.fromJson(const {
      'boothId': 41,
      'name': '학생회 포토부스',
      'category': '기타',
      'type': 'special',
      'status': 'preparing',
      'grade': null,
      'floorId': 12,
      'x': 0.5,
      'y': 0.5,
    });

    expect(marker.type, BoothType.special);
    expect(marker.grade, isNull);
  });

  test('더미는 API 모양 JSON 에서 만들어진다', () {
    expect(mapMarkersDummy, hasLength(8));
    expect(mapMarkersDummy.map((m) => m.boothId).toSet(), hasLength(8));
    for (final marker in mapMarkersDummy) {
      expect(marker.x, inInclusiveRange(0, 1));
      expect(marker.y, inInclusiveRange(0, 1));
      expect(marker.spaceId, isNotNull);
    }
  });

  test('아는 카테고리에만 아이콘이 붙고 모르는 값은 기본 아이콘이다', () {
    expect(BoothCategoryIcon.known, {
      '분식': Icons.ramen_dining,
      '간식': Icons.bakery_dining,
      '음료': Icons.local_cafe,
      '한식': Icons.rice_bowl,
      '굿즈': Icons.shopping_bag,
      '체험': Icons.sports_esports,
      '전시': Icons.palette,
    });
    expect(BoothCategoryIcon.of('간식'), Icons.bakery_dining);
    expect(BoothCategoryIcon.of(' 음료 '), Icons.local_cafe);
    expect(BoothCategoryIcon.of('기타'), Icons.storefront);
    expect(BoothCategoryIcon.of('특별부스'), Icons.storefront);
    expect(BoothCategoryIcon.of(''), BoothCategoryIcon.fallback);
  });
}
