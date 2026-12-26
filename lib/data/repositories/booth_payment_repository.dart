import '../api/api_client.dart';
import '../models/booth_payment.dart';
import '../models/booth_ops.dart';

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

  /// 운영 요약은 카드와 결제 목록에서 같은 모델을 사용합니다.
  Future<BoothOps> ops(int boothId) async {
    final state = BoothOps.fromJson(await _api.getJson('/booths/$boothId/ops'));
    if (state.boothId != boothId) {
      throw const FormatException('다른 부스의 운영 응답이에요');
    }
    return state;
  }

  /// 페이지에 불러온 개수를 오늘 전체 결제 건수로 표시하지 않습니다.
  Future<int> todayPaymentCount(int boothId) async =>
      (await ops(boothId)).paymentCount;

  void close() => _api.close();
}
