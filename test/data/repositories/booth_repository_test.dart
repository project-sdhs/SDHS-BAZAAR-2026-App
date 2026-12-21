import 'dart:convert';

import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/repositories/booth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

BoothRepository repo(Object body, {int status = 200}) => BoothRepository(
  ApiClient(
    baseUrl: 'http://test',
    httpClient: MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/booths/popular');
      return http.Response(
        jsonEncode(body),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }),
  ),
);

void main() {
  test('인기 부스 순위와 같은 응답의 baseTime을 보존한다', () async {
    final repository = repo({
      'baseTime': '2026-10-23T03:10:00Z',
      'items': [
        {'rank': 2, 'boothId': 23, 'name': '2-3 타코야끼', 'paymentCount': 97},
        {'rank': 1, 'boothId': 7, 'name': '3-1 로제떡볶이', 'paymentCount': 128},
      ],
    });
    addTearDown(repository.close);
    final result = await repository.popularBooths();
    expect(result.baseTime, DateTime.utc(2026, 10, 23, 3, 10));
    expect(result.items.map((b) => b.rank), [1, 2]);
    expect(result.items.first.boothId, 7);
    expect(result.items.first.name, '3-1 로제떡볶이');
    expect(result.items.first.paymentCount, 128);
  });

  test('빈 응답에도 서버 baseTime을 보존한다', () async {
    final repository = repo({
      'baseTime': '2026-12-17T12:37:00+09:00',
      'items': [],
    });
    addTearDown(repository.close);
    final result = await repository.popularBooths();
    expect(result.items, isEmpty);
    expect(result.baseTime, DateTime.utc(2026, 12, 17, 3, 37));
  });

  for (final invalid in [null, 'not-a-time', '2026-12-17T12:37:00']) {
    test('잘못된 baseTime $invalid 은 현재 시각으로 대체하지 않고 실패한다', () async {
      final repository = repo({'baseTime': invalid, 'items': []});
      addTearDown(repository.close);
      await expectLater(repository.popularBooths(), throwsFormatException);
    });
  }

  for (final body in [
    <String, Object?>{},
    {
      'baseTime': '2026-12-17T03:37:00Z',
      'items': [1],
    },
  ]) {
    test('잘못된 items 응답은 실패한다: $body', () async {
      final repository = repo(body);
      addTearDown(repository.close);
      await expectLater(repository.popularBooths(), throwsFormatException);
    });
  }

  test('인기 조회 서버 오류를 전달한다', () async {
    final repository = repo({'message': '서버 오류'}, status: 500);
    addTearDown(repository.close);
    await expectLater(repository.popularBooths(), throwsA(isA<ApiException>()));
  });
}
