import '../models/map_floor_index.dart';

/// `GET /booths/locations` 위치 트리 더미 (서버 SRV-24 연동 전).
///
/// 명세 예시로 확인한 건 본관 1층 = 1, 신관 2층 = 12 뿐입니다. 나머지 id 와 운동장은 임시 값이라
/// 연동 때 실제 응답으로 바뀝니다.
const List<Map<String, Object?>> mapLocationsDummy = [
  {
    'id': 1,
    'name': '본관',
    'floors': [
      {'id': 1, 'name': '1층'},
      {'id': 2, 'name': '2층'},
      {'id': 3, 'name': '3층'},
    ],
  },
  {
    'id': 2,
    'name': '신관',
    'floors': [
      {'id': 11, 'name': '1층'},
      {'id': 12, 'name': '2층'},
      {'id': 13, 'name': '3층'},
    ],
  },
  {
    'id': 3,
    'name': '운동장',
    'floors': [
      {'id': 21, 'name': '운동장'},
    ],
  },
];

final MapFloorIndex mapFloorIndexDummy = MapFloorIndex.fromLocations(
  mapLocationsDummy,
);
