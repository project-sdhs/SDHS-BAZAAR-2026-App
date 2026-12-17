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
    this.description,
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

  /// 부스 소개 글 (마크다운, 서버 SRV-23 `description`). 비어 있으면 null 이고, 소개 영역 · 탭을 숨깁니다.
  ///
  /// 본문 속 금액은 `200C` · `200크레딧` 으로 적으면 숫자 + 코인으로 보여 줍니다.
  final String? description;

  /// 메뉴 (명세 `Menu`, 표시 순서대로)
  final List<PayMenu> menus;
  final List<BoothOperator> operators;

  factory BoothDetail.fromJson(Map<String, dynamic> json) {
    final description = (json['description'] as String?)?.trim();
    return BoothDetail(
      id: json['id'] as String,
      name: json['name'] as String,
      className: json['className'] as String,
      isOpen: json['isOpen'] as bool,
      location: json['location'] as String,
      openHours: json['openHours'] as String,
      imageUrl: json['imageUrl'] as String?,
      description: description == null || description.isEmpty
          ? null
          : description,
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
    'description': description,
    'menus': [for (final menu in menus) menu.toJson()],
    'operators': [for (final operator in operators) operator.toJson()],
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
