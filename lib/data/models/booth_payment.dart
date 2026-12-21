/// 운영 결제 API의 메뉴 항목. 단가나 메뉴 ID는 이 응답에 없습니다.
class BoothPaymentItem {
  const BoothPaymentItem({required this.name, required this.quantity});
  final String name;
  final int quantity;

  factory BoothPaymentItem.fromJson(Object? value) {
    if (value is! Map<String, Object?> ||
        value['name'] is! String ||
        value['quantity'] is! int ||
        (value['quantity']! as int) <= 0) {
      throw const FormatException('운영 결제 메뉴 형식이 올바르지 않아요');
    }
    return BoothPaymentItem(
      name: value['name']! as String,
      quantity: value['quantity']! as int,
    );
  }
}

/// 서버가 차감 완료 후 운영 목록에 올린 결제입니다.
/// buyerMasked는 서버가 가린 문자열 그대로 표시하며 원본 이름을 받지 않습니다.
class BoothPayment {
  BoothPayment({
    required this.id,
    required this.no,
    required this.itemsSummary,
    required this.total,
    required this.paidAt,
    required this.buyerMasked,
    required List<BoothPaymentItem> items,
  }) : items = List.unmodifiable(items);

  final int id;
  final int no;
  final List<BoothPaymentItem> items;
  final String itemsSummary;
  final int total;
  final DateTime paidAt;
  final String buyerMasked;

  factory BoothPayment.fromJson(Object? value) {
    if (value is! Map<String, Object?> ||
        value['id'] is! int ||
        value['no'] is! int ||
        (value['id']! as int) <= 0 ||
        (value['no']! as int) <= 0 ||
        value['itemsSummary'] is! String ||
        value['total'] is! int ||
        (value['total']! as int) < 0 ||
        value['buyerMasked'] is! String ||
        value['items'] is! List) {
      throw const FormatException('운영 결제 형식이 올바르지 않아요');
    }
    final time = value['paidAt'];
    final paidAt = time is String ? DateTime.tryParse(time) : null;
    if (paidAt == null || !paidAt.isUtc) {
      throw const FormatException('결제 시각에 시간대가 필요해요');
    }
    return BoothPayment(
      id: value['id']! as int,
      no: value['no']! as int,
      itemsSummary: value['itemsSummary']! as String,
      total: value['total']! as int,
      paidAt: paidAt,
      buyerMasked: value['buyerMasked']! as String,
      items: (value['items']! as List).map(BoothPaymentItem.fromJson).toList(),
    );
  }
}

class BoothPaymentPage {
  BoothPaymentPage({
    required List<BoothPayment> items,
    required this.nextCursor,
  }) : items = List.unmodifiable(items);
  final List<BoothPayment> items;

  /// 커서는 해석하거나 번호에서 만들지 않고 다음 요청으로 그대로 전달합니다.
  final String? nextCursor;

  factory BoothPaymentPage.fromJson(Object? value) {
    if (value is! Map<String, Object?> ||
        value['items'] is! List ||
        !value.containsKey('nextCursor')) {
      throw const FormatException('운영 결제 목록 형식이 올바르지 않아요');
    }
    final cursor = value['nextCursor'];
    if (cursor != null && cursor is! String && cursor is! int) {
      throw const FormatException('운영 결제 커서 형식이 올바르지 않아요');
    }
    if (cursor is String && cursor.isEmpty) {
      throw const FormatException('빈 커서 대신 null이 필요해요');
    }
    return BoothPaymentPage(
      items: (value['items']! as List).map(BoothPayment.fromJson).toList(),
      nextCursor: cursor?.toString(),
    );
  }
}
