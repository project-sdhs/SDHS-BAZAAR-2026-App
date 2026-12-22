import '../api/api_client.dart';
import '../models/booth_payment.dart';

class BoothPaymentRepository {
  BoothPaymentRepository(this._api);
  final ApiClient _api;

  /// 번호 검색은 서버의 no 조건을 사용하며, 일반 목록은 cursor로 이어 읽습니다.
  Future<BoothPaymentPage> payments(
    int boothId, {
    String? cursor,
    int? no,
  }) async => BoothPaymentPage.fromJson(
    await _api.getJson(
      '/booths/$boothId/payments',
      query: cursor == null && no == null
          ? null
          : {'cursor': ?cursor, 'no': ?no?.toString()},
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
