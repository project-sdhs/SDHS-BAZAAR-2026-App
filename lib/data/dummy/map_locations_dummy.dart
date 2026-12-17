import '../models/map_floor_index.dart';

/// `GET /booths/locations` 위치 트리 더미 (서버 SRV-24 연동 전).
///
/// 층은 명세의 `Floor` 모양 `{id, level, label, mapImageUrl, widthM, heightM, zones}` 입니다.
/// 명세 예시로 확인한 건 본관 1층(id 1, level 1) · 신관 2층(id 12, level 2) 뿐이고, 나머지 id ·
/// 크기 · 운동장은 임시 값이라 연동 때 실제 응답으로 바뀝니다.
final List<Map<String, Object?>> mapLocationsDummy = [
  {
    'id': 1,
    'name': '본관',
    'floors': [
      _floor(1, 1, '본관 1층'),
      _floor(2, 2, '본관 2층'),
      _floor(3, 3, '본관 3층'),
    ],
  },
  {
    'id': 2,
    'name': '신관',
    'floors': [
      _floor(11, 1, '신관 1층'),
      _floor(12, 2, '신관 2층'),
      _floor(13, 3, '신관 3층'),
    ],
  },
  {
    'id': 3,
    'name': '운동장',
    'floors': [_floor(21, 1, '운동장')],
  },
];

/// 명세 `Floor` 한 개
Map<String, Object?> _floor(int id, int level, String label) => {
  'id': id,
  'level': level,
  'label': label,
  'mapImageUrl': null,
  'widthM': 60,
  'heightM': 30,
  'zones': const <Object?>[],
};

final MapFloorIndex mapFloorIndexDummy = MapFloorIndex.fromLocations(
  mapLocationsDummy,
);
