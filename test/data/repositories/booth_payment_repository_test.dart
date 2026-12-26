import 'dart:convert';

import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/models/booth_payment.dart';
import 'package:bazaar_app/data/repositories/booth_payment_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/booth_live_fixtures.dart';
import '../../support/booth_payment_fixtures.dart';

http.Response json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  test('API에 없는 status·원본 이름·단가·메뉴 ID 없이 운영 결제를 읽는다', () {
    final source = boothPaymentJson(31, buyerMasked: '남**수');
    final item = BoothPayment.fromJson(source);
    expect(item.no, 31);
    expect(item.buyerMasked, '남**수');
    expect(item.items.single.quantity, 2);
    expect(item.itemsSummary, '치즈 타코야끼 6알 × 2');
    expect(item.total, 7000);
    expect(source.containsKey('payerName'), isFalse);
    expect(source.containsKey('status'), isFalse);
  });

  test('서버 마스킹이 없으면 원본 이름으로 대체하지 않는다', () {
    final source = boothPaymentJson(31)..remove('buyerMasked');
    source['payerName'] = '이재원';
    expect(() => BoothPayment.fromJson(source), throwsFormatException);
  });

  for (final value in [null, '잘못된 시각', '2026-12-18T12:41:00']) {
    test('시간대 없는 시각을 임의로 해석하지 않는다: $value', () {
      expect(
        () => BoothPayment.fromJson({...boothPaymentJson(31), 'paidAt': value}),
        throwsFormatException,
      );
    });
  }

  test('첫 GET과 다음 페이지에 서버의 불투명 커서를 그대로 전달한다', () async {
    const token = 'next:30+/=';
    var calls = 0;
    final repo = BoothPaymentRepository(
      ApiClient(
        baseUrl: 'http://test',
        httpClient: MockClient((request) async {
          calls++;
          expect(request.method, 'GET');
          expect(request.url.path, '/booths/23/payments');
          expect(
            request.url.queryParameters,
            calls == 1 ? isEmpty : {'cursor': token},
          );
          return json({
            'items': [boothPaymentJson(calls == 1 ? 31 : 30)],
            'nextCursor': calls == 1 ? token : null,
          });
        }),
      ),
    );
    addTearDown(repo.close);
    final first = await repo.payments(23);
    final second = await repo.payments(23, cursor: first.nextCursor);
    expect(first.items.single.no, 31);
    expect(second.items.single.no, 30);
    expect(second.nextCursor, isNull);
  });

  test('숫자 커서는 HTTP 문자열로 전달하고 null은 끝으로 보존한다', () {
    expect(
      BoothPaymentPage.fromJson({'items': [], 'nextCursor': 30}).nextCursor,
      '30',
    );
    expect(
      BoothPaymentPage.fromJson({'items': [], 'nextCursor': null}).nextCursor,
      isNull,
    );
  });

  for (final body in [
    <String, Object?>{},
    {'items': [], 'nextCursor': {}},
    {
      'items': [1],
      'nextCursor': null,
    },
  ]) {
    test('잘못된 페이지 응답을 빈 성공으로 바꾸지 않는다: $body', () {
      expect(() => BoothPaymentPage.fromJson(body), throwsFormatException);
    });
  }

  test('전체 오늘 결제 건수는 운영 요약 응답에서 읽는다', () async {
    final repo = BoothPaymentRepository(
      ApiClient(
        baseUrl: 'http://test',
        httpClient: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/booths/23/ops');
          return json(boothOpsJson(23, paymentCount: 97));
        }),
      ),
    );
    addTearDown(repo.close);
    expect(await repo.todayPaymentCount(23), 97);
  });

  for (final status in [401, 403, 503]) {
    test('HTTP $status 실패를 화면에 전달한다', () async {
      final repo = BoothPaymentRepository(
        ApiClient(
          baseUrl: 'http://test',
          httpClient: MockClient(
            (_) async =>
                json({'code': 'TEST_ERROR', 'message': '조회 실패'}, status),
          ),
        ),
      );
      addTearDown(repo.close);
      await expectLater(
        repo.payments(23),
        throwsA(
          isA<ApiException>().having(
            (error) => error.statusCode,
            'status',
            status,
          ),
        ),
      );
    });
  }
  test('번호 조건을 no로 보내고 커서와 함께 전달해도 보존한다', () async {
    final queries = <Map<String, String>>[];
    final repo = BoothPaymentRepository(
      ApiClient(
        baseUrl: 'http://test',
        httpClient: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/booths/23/payments');
          queries.add(Map.from(request.url.queryParameters));
          return json({
            'items': [boothPaymentJson(29)],
            'nextCursor': null,
          });
        }),
      ),
    );
    addTearDown(repo.close);
    final result = await repo.payments(23, no: 29);
    expect(result.items.single.no, 29);
    await repo.payments(23, no: 29, cursor: '30');
    expect(queries, [
      {'no': '29'},
      {'no': '29', 'cursor': '30'},
    ]);
  });
}
