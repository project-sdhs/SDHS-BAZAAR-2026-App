import 'dart:convert';

import 'package:bazaar_app/data/api/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('file 칸과 자동 boundary를 사용하고 JSON Content-Type을 섞지 않는다', () async {
    final api = ApiClient(
      baseUrl: 'http://test',
      httpClient: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/booths/42/menus/307/image');
        expect(
          request.headers['content-type'],
          startsWith('multipart/form-data; boundary='),
        );
        expect(request.headers['accept'], 'application/json');
        expect(request.headers['authorization'], 'Bearer test');
        final body = latin1.decode(request.bodyBytes);
        expect(
          body.toLowerCase(),
          contains('name="file"; filename="menu.png"'),
        );
        expect(body, contains(String.fromCharCodes([1, 2, 3])));
        return http.Response('{"imageUrl":"/files/menus/server.webp"}', 200);
      }),
    );
    addTearDown(api.close);
    final result = await api.postFileJson(
      '/booths/42/menus/307/image',
      filename: 'menu.png',
      bytes: [1, 2, 3],
      headers: {'Authorization': 'Bearer test'},
    );
    expect(result, {'imageUrl': '/files/menus/server.webp'});
  });

  for (final status in [401, 413, 415, 503]) {
    test('업로드 HTTP $status 오류를 상태와 함께 전달한다', () async {
      final api = ApiClient(
        baseUrl: 'http://test',
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'code': 'VALIDATION_FAILED',
              'message': '업로드 실패',
              'fields': {'file': '사진을 확인해 주세요'},
            }),
            status,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      );
      addTearDown(api.close);
      await expectLater(
        api.postFileJson('/photo', filename: 'menu.png', bytes: [1]),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'status', status)
              .having((e) => e.fields, 'fields', {'file': '사진을 확인해 주세요'}),
        ),
      );
    });
  }
  test('업로드 연결 실패도 공통 네트워크 오류로 변환한다', () async {
    final api = ApiClient(
      httpClient: MockClient(
        (_) async => throw http.ClientException('offline'),
      ),
    );
    addTearDown(api.close);
    await expectLater(
      api.postFileJson('/photo', filename: 'menu.png', bytes: [1]),
      throwsA(isA<ApiNetworkException>()),
    );
  });
  test('업로드 응답 읽기에도 공통 시간 제한을 적용한다', () async {
    final api = ApiClient(
      timeout: const Duration(milliseconds: 1),
      httpClient: MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return http.Response('{}', 200);
      }),
    );
    addTearDown(api.close);
    await expectLater(
      api.postFileJson('/photo', filename: 'menu.png', bytes: [1]),
      throwsA(isA<ApiTimeoutException>()),
    );
  });
}
