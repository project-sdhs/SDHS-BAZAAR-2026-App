import '../api/api_client.dart';
import '../models/booth_payment.dart';

class BoothPaymentRepository {
  BoothPaymentRepository(this._api);
  final ApiClient _api;

  Future<BoothPaymentPage> payments(int boothId, {String? cursor}) async =>
      BoothPaymentPage.fromJson(
        await _api.getJson(
          '/booths/$boothId/payments',
          query: cursor == null ? null : {'cursor': cursor},
        ),
      );

  /// 페이지에 불러온 개수를 오늘 전체 결제 건수로 표시하지 않습니다.
  Future<int> todayPaymentCount(int boothId) async {
    final body = await _api.getJson('/booths/$boothId/ops');
    if (body is! Map<String, Object?> ||
        body['today'] is! Map<String, Object?>) {
      throw const FormatException('운영 요약 형식이 올바르지 않아요');
    }
    final count = (body['today']! as Map<String, Object?>)['paymentCount'];
    if (count is! int || count < 0) {
      throw const FormatException('결제 건수가 올바르지 않아요');
    }
    return count;
  }

  void close() => _api.close();
}
