/// 지도에서 고를 수 있는 층 (위에서 아래 순서).
///
/// 화면에 보여 주는 층일 뿐이고 서버 층 id 는 들고 있지 않습니다. 서버 층 id 는 층수와 별개인
/// 식별자라서(본관 1층 = 1, 신관 2층 = 12), 위치 트리에서 받은 이름으로 `MapFloorIndex` 가 이어 줍니다.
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

  static final RegExp _levelPattern = RegExp(r'^(\d+)\s*(층|F)$');

  /// 위치 트리의 층 이름(`1층`, `2F`, `운동장`)에 맞는 층. 모르는 이름이면 null.
  static MapFloor? ofLocationName(String name) {
    final trimmed = name.trim();
    if (trimmed.contains(playground.label)) return playground;
    final level = int.tryParse(_levelPattern.firstMatch(trimmed)?[1] ?? '');
    for (final floor in values) {
      if (floor.level != null && floor.level == level) return floor;
    }
    return null;
  }
}
