import 'dart:convert';

import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/repositories/booth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  BoothRepository repository(Object? body, {int status = 200}) {
    final repo = BoothRepository(
      ApiClient(
        baseUrl: 'http://test',
        httpClient: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/booths');
          expect(request.url.queryParameters, {'status': 'open'});
          return http.Response(
            jsonEncode(body),
            status,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      ),
    );
    addTearDown(repo.close);
    return repo;
  }

  test('status=open 전체 items 개수를 세고 같은 저장소를 재사용한다', () async {
    final repo = repository({
      'items': [
        {'id': 1},
        {'id': 2},
        {'id': 3},
      ],
      'count': 99,
    });
    expect(await repo.openBoothCount(), 3);
    expect(await repo.openBoothCount(), 3);
  });

  test('빈 목록은 0곳이다', () async {
    expect(await repository({'items': []}).openBoothCount(), 0);
  });

  for (final body in [
    null,
    {},
    {'items': null},
    {'items': 1},
    {
      'items': [1],
    },
  ]) {
    test('잘못된 목록 응답 $body 는 오류로 처리한다', () async {
      await expectLater(
        repository(body).openBoothCount(),
        throwsFormatException,
      );
    });
  }

  test('서버 실패를 화면에서 처리할 수 있도록 전달한다', () async {
    await expectLater(
      repository({'message': '실패'}, status: 500).openBoothCount(),
      throwsA(isA<ApiException>()),
    );
  });
}
