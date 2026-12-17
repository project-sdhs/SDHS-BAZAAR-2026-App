/// 지도에서 고를 수 있는 층 (위에서 아래 순서).
///
/// 화면에 보여 주는 층일 뿐이고 서버 층 id 는 들고 있지 않습니다. 서버 층 id 는 층수와 별개인
/// 식별자라서(본관 1층 = 1, 신관 2층 = 12), 위치 트리의 층수(`level`)로 `MapFloorIndex` 가 이어 줍니다.
enum MapFloor {
  floor3(label: '3F', level: 3, mapFloorId: '3F'),
  floor2(label: '2F', level: 2, mapFloorId: '2F'),
  floor1(label: '1F', level: 1, mapFloorId: '1F'),
  playground(label: '운동장');

  const MapFloor({required this.label, this.level, this.mapFloorId});

  /// 층 선택 버튼에 쓰는 글자
  final String label;

  /// 실내 층수. 운동장은 null.
  final int? level;

  /// 3D 지도(assets/maps/campus.json)의 층 id. 실내가 아닌 운동장은 null 이라 2D 로 보여 줍니다.
  final String? mapFloorId;

  /// 처음 지도를 열 때 보여 주는 층
  static const MapFloor initial = MapFloor.floor2;

  /// 위치 트리의 층 하나에 맞는 화면 층. 맞는 층이 없으면 null.
  ///
  /// 운동장은 실내 층이 아니라서 층수가 아니라 이름으로 구분합니다: 건물 이름이나 층
  /// [label] 에 `운동장` 이 들어 있으면 운동장입니다. 나머지는 숫자 [level] 로 실내 층을 찾습니다.
  static MapFloor? ofLocation({
    required int? level,
    String? label,
    String? buildingName,
  }) {
    if ((buildingName?.contains(playground.label) ?? false) ||
        (label?.contains(playground.label) ?? false)) {
      return playground;
    }
    if (level == null) return null;
    for (final floor in values) {
      if (floor.level == level) return floor;
    }
    return null;
  }
}
