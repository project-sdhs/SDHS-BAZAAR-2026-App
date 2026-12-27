import 'booth.dart';

class BoothOps {
  const BoothOps({
    required this.boothId,
    required this.status,
    required this.orderingPaused,
    required this.hidden,
    this.pausedAt,
    required this.paymentCount,
    required this.amount,
    required this.refundCount,
    required this.refundAmount,
  });
  final int boothId;
  final BoothStatus status;
  final bool orderingPaused;
  final bool hidden;
  final DateTime? pausedAt;
  final int paymentCount;
  final int amount;
  final int refundCount;
  final int refundAmount;

  factory BoothOps.fromJson(Object? value) {
    if (value is! Map<String, Object?> ||
        value['boothId'] is! int ||
        value['status'] is! String ||
        value['orderingPaused'] is! bool ||
        value['hidden'] is! bool ||
        value['today'] is! Map<String, Object?>) {
      throw const FormatException('운영 상태 응답을 읽을 수 없어요');
    }
    final today = value['today']! as Map<String, Object?>;
    int count(String name) {
      final item = today[name];
      if (item is! int || item < 0) {
        throw const FormatException('운영 집계가 올바르지 않아요');
      }
      return item;
    }

    final paused = value['pausedAt'];
    final pausedAt = paused is String ? DateTime.tryParse(paused) : null;
    if (paused != null && (pausedAt == null || !pausedAt.isUtc)) {
      throw const FormatException('정지 시각에 시간대가 필요해요');
    }
    final id = value['boothId']! as int;
    if (id <= 0) throw const FormatException('부스 ID가 올바르지 않아요');
    return BoothOps(
      boothId: id,
      status: BoothStatus.parse(value['status']! as String),
      orderingPaused: value['orderingPaused']! as bool,
      hidden: value['hidden']! as bool,
      pausedAt: pausedAt,
      paymentCount: count('paymentCount'),
      amount: count('amount'),
      refundCount: count('refundCount'),
      refundAmount: count('refundAmount'),
    );
  }
}
