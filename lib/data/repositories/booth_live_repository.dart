import '../api/api_client.dart';
import '../api/server_event.dart';
import '../models/booth_ops.dart';
import 'booth_payment_repository.dart';

/// 운영진 SSE는 결제 채널만 사용합니다. 메뉴판 전용 기기 토큰을 사용하지 않습니다.
class BoothLiveRepository {
  BoothLiveRepository(this._api, this._payments);
  final BoothPaymentRepository _payments;
  final ApiClient _api;

  Future<BoothOps> ops(int boothId) => _payments.ops(boothId);
  Future<BoothOps> ordering(int boothId, bool paused) async => _ops(
    boothId,
    await _api.patchJson('/booths/$boothId/ordering', body: {'paused': paused}),
  );
  Stream<ServerEvent> events(int boothId, {String? lastEventId}) =>
      _api.eventStream(
        '/booths/$boothId/payments/stream',
        lastEventId: lastEventId,
      );

  BoothOps _ops(int boothId, Object? body) {
    final state = BoothOps.fromJson(body);
    if (state.boothId != boothId) {
      throw const FormatException('다른 부스의 운영 응답이에요');
    }
    return state;
  }

  void close() => _api.close();
}
