import 'qr_pay.dart';

/// 부스 상세 화면 모델. 목록용 `Booth`(booth.dart)와 이름이 겹쳐서 `BoothDetail` 로 나눴어요.
class BoothDetail {
  const BoothDetail({
    required this.id,
    required this.name,
    required this.className,
    required this.isOpen,
    required this.location,
    required this.openHours,
    this.imageUrl,
    this.intro,
    this.menus = const [],
    this.operators = const [],
  });

  final String id;
  final String name;
  final String className;
  final bool isOpen;
  final String location;
  final String openHours;
  final String? imageUrl;

  /// 부스 소개 카드. 없으면 소개 영역 · 탭을 숨깁니다.
  final BoothIntro? intro;

  /// 메뉴 (명세 `Menu`, 표시 순서대로)
  final List<PayMenu> menus;
  final List<BoothOperator> operators;

  factory BoothDetail.fromJson(Map<String, dynamic> json) {
    final intro = json['intro'];
    return BoothDetail(
      id: json['id'] as String,
      name: json['name'] as String,
      className: json['className'] as String,
      isOpen: json['isOpen'] as bool,
      location: json['location'] as String,
      openHours: json['openHours'] as String,
      imageUrl: json['imageUrl'] as String?,
      intro: intro is Map<String, dynamic> ? BoothIntro.fromJson(intro) : null,
      menus: [
        for (final item in json['menus'] as List<dynamic>? ?? const [])
          PayMenu.fromJson(item as Map<String, Object?>),
      ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
      operators: [
        for (final item in json['operators'] as List<dynamic>? ?? const [])
          BoothOperator.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'className': className,
    'isOpen': isOpen,
    'location': location,
    'openHours': openHours,
    'imageUrl': imageUrl,
    'intro': intro?.toJson(),
    'menus': [for (final menu in menus) menu.toJson()],
    'operators': [for (final operator in operators) operator.toJson()],
  };
}

/// 부스 소개 카드 내용 (제목 · 본문 · 안내 목록).
class BoothIntro {
  const BoothIntro({
    required this.title,
    required this.body,
    this.notes = const [],
  });

  final String title;
  final String body;

  /// 본문 아래 `·` 로 붙는 안내 문장들
  final List<String> notes;

  factory BoothIntro.fromJson(Map<String, dynamic> json) {
    return BoothIntro(
      title: json['title'] as String,
      body: json['body'] as String,
      notes: [
        for (final note in json['notes'] as List<dynamic>? ?? const [])
          note as String,
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'body': body,
    'notes': notes,
  };
}

class BoothOperator {
  const BoothOperator({required this.name, required this.role});

  final String name;
  final String role;

  factory BoothOperator.fromJson(Map<String, dynamic> json) {
    return BoothOperator(
      name: json['name'] as String,
      role: json['role'] as String,
    );
  }

  Map<String, dynamic> toJson() => {'name': name, 'role': role};
}
