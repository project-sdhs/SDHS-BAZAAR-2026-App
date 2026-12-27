import 'dart:convert';

import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/api/server_event.dart';
import 'package:bazaar_app/data/repositories/booth_live_repository.dart';
import 'package:bazaar_app/data/repositories/booth_payment_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, Object?> boothOpsJson(
  int id, {
  int paymentCount = 3,
  int amount = 7000,
  bool paused = false,
  String status = 'open',
  int refundCount = 0,
  int refundAmount = 0,
}) => {
  'boothId': id,
  'status': status,
  'hidden': false,
  'orderingPaused': paused,
  'pausedAt': paused ? '2026-12-22T03:45:00Z' : null,
  'pausedBy': null,
  'today': {
    'paymentCount': paymentCount,
    'amount': amount,
    'refundCount': refundCount,
    'refundAmount': refundAmount,
  },
};

/// 기존 화면 검사는 HTTP 조회만 검사하고 SSE 네트워크를 만들지 않습니다.
class QuietBoothLiveRepository extends BoothLiveRepository {
  QuietBoothLiveRepository(BoothPaymentRepository payments)
    : super(
        ApiClient(
          httpClient: MockClient(
            (_) async => throw StateError('실시간 요청은 이 검사에서 사용하지 않습니다'),
          ),
        ),
        payments,
      );
  @override
  Stream<ServerEvent> events(int boothId, {String? lastEventId}) =>
      Stream<ServerEvent>.multi((_) {});
}

BoothPaymentRepository fakeOpsRepository() => BoothPaymentRepository(
  ApiClient(
    baseUrl: 'http://test',
    httpClient: MockClient(
      (request) async => http.Response(
        jsonEncode(boothOpsJson(int.parse(request.url.path.split('/')[2]))),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    ),
  ),
);
