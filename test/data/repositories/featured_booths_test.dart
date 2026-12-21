import 'dart:convert';

import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/repositories/booth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  BoothRepository repository(Object body, {int status = 200}) =>
      BoothRepository(
        ApiClient(
          baseUrl: 'http://test',
          httpClient: MockClient((request) async {
            expect(request.method, 'GET');
            expect(request.url.path, '/booths/featured');
            expect(request.url.queryParameters, isEmpty);
            return http.Response(
              jsonEncode(body),
              status,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        ),
      );

  test('featured 관리자 지정 순서를 ID나 이름으로 다시 정렬하지 않는다', () async {
    final repo = repository({
      'items': [
        for (final id in [102, 101])
          {
            'id': id,
            'name': '특별 부스 $id',
            'category': '굿즈',
            'type': 'special',
            'status': 'open',
            'menuCount': 3,
            'minPrice': 1500,
            'featuredOrder': id == 102 ? 1 : 2,
          },
      ],
    });
    addTearDown(repo.close);
    final result = await repo.featuredBooths();
    expect(result.map((b) => b.id), [102, 101]);
    expect(result.first.minPrice, 1500);
  });

  test('빈 featured 목록을 보존한다', () async {
    final repo = repository({'items': []});
    addTearDown(repo.close);
    expect(await repo.featuredBooths(), isEmpty);
  });

  test('잘못된 featured 응답을 오류로 전달한다', () async {
    final repo = repository({
      'items': [1],
    });
    addTearDown(repo.close);
    await expectLater(repo.featuredBooths(), throwsFormatException);
  });

  test('featured 서버 실패를 전달한다', () async {
    final repo = repository({'message': '오류'}, status: 500);
    addTearDown(repo.close);
    await expectLater(repo.featuredBooths(), throwsA(isA<ApiException>()));
  });
}
