import '../../support/menu_photo_fixture.dart';

import 'dart:convert';

import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/repositories/booth_menu_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const responseMenu = {
  'id': 304,
  'name': '라무네',
  'description': null,
  'price': 2000,
  'onSale': false,
  'sortOrder': 4,
  'imageUrl': null,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final route in ['create', 'update', 'sale']) {
    test('$route 문서 경로로 본문을 전달하고 서버가 확정한 PayMenu를 반환한다', () async {
      final body = route == 'sale'
          ? <String, Object?>{'onSale': false}
          : <String, Object?>{'name': '라무네', 'price': 2000, 'onSale': false};
      final api = ApiClient(
        baseUrl: 'http://test',
        httpClient: MockClient((request) async {
          expect(request.method, route == 'create' ? 'POST' : 'PATCH');
          expect(
            request.url.path,
            route == 'create'
                ? '/booths/23/menus'
                : route == 'sale'
                ? '/booths/23/menus/304/sale'
                : '/booths/23/menus/304',
          );
          expect(jsonDecode(request.body), body);
          expect(request.headers['Content-Type'], 'application/json');
          return http.Response(
            jsonEncode(responseMenu),
            route == 'create' ? 201 : 200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final repo = BoothMenuRepository(api);
      addTearDown(repo.close);
      final menu = route == 'create'
          ? await repo.createMenu(23, body: body)
          : route == 'sale'
          ? await repo.updateSale(23, 304, onSale: false)
          : await repo.updateMenu(23, 304, body: body);
      expect(menu.id, 304);
      expect(menu.onSale, isFalse);
      expect(menu.name, '라무네');
      expect(menu.price, 2000);
    });
  }

  for (final status in [400, 401, 403, 404, 503]) {
    test('메뉴 저장 $status 오류를 삼키지 않고 호출자에게 전달한다', () async {
      final repo = BoothMenuRepository(
        ApiClient(
          baseUrl: 'http://test',
          httpClient: MockClient(
            (_) async => http.Response(
              jsonEncode({'code': 'TEST_ERROR', 'message': '처리할 수 없어요'}),
              status,
              headers: {'content-type': 'application/json; charset=utf-8'},
            ),
          ),
        ),
      );
      addTearDown(repo.close);
      await expectLater(
        repo.updateSale(23, 304, onSale: false),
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
  test('메뉴 최초 조회 GET 경로와 items 순서를 유지한다', () async {
    final repo = BoothMenuRepository(
      ApiClient(
        baseUrl: 'http://test',
        httpClient: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/booths/42/menus');
          expect(request.url.queryParameters, isEmpty);
          return http.Response(
            jsonEncode({
              'items': [
                {...responseMenu, 'id': 307, 'sortOrder': 1},
                {...responseMenu, 'id': 304, 'sortOrder': 2},
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      ),
    );
    addTearDown(repo.close);
    expect((await repo.menus(42)).map((menu) => menu.id), [307, 304]);
  });

  for (final body in [
    <String, Object?>{},
    {
      'items': [1],
    },
  ]) {
    test('잘못된 메뉴 목록 응답은 빈 목록으로 숨기지 않는다: $body', () async {
      final repo = BoothMenuRepository(
        ApiClient(
          baseUrl: 'http://test',
          httpClient: MockClient(
            (_) async => http.Response(
              jsonEncode(body),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            ),
          ),
        ),
      );
      addTearDown(repo.close);
      await expectLater(repo.menus(23), throwsFormatException);
    });
  }

  test('판매 상태 응답의 메뉴 ID가 다르면 잘못된 행을 바꾸지 않는다', () async {
    final repo = BoothMenuRepository(
      ApiClient(
        baseUrl: 'http://test',
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({...responseMenu, 'id': 999}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      ),
    );
    addTearDown(repo.close);
    await expectLater(
      repo.updateSale(23, 304, onSale: false),
      throwsFormatException,
    );
  });
  test('현재 부스·메뉴 ID의 사진 주소로 file을 올리고 서버 imageUrl을 읽는다', () async {
    final photo = await menuTestPhoto();
    final repo = BoothMenuRepository(
      ApiClient(
        baseUrl: 'http://test',
        httpClient: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/booths/42/menus/307/image');
          expect(
            request.headers['content-type'],
            startsWith('multipart/form-data; boundary='),
          );
          final multipart = latin1.decode(request.bodyBytes);
          expect(
            multipart.toLowerCase(),
            contains('name="file"; filename="menu.png"'),
          );
          expect(multipart, contains(latin1.decode(photo.bytes)));
          return http.Response(
            '{"imageUrl":"/files/menus/307-server.webp"}',
            200,
          );
        }),
      ),
    );
    addTearDown(repo.close);
    expect(
      await repo.uploadMenuPhoto(42, 307, photo),
      '/files/menus/307-server.webp',
    );
  });
  for (final body in [
    <String, Object?>{},
    {'imageUrl': ''},
    {'imageUrl': 123},
  ]) {
    test('잘못된 사진 업로드 응답을 성공으로 처리하지 않는다: $body', () async {
      final photo = await menuTestPhoto();
      final repo = BoothMenuRepository(
        ApiClient(
          httpClient: MockClient(
            (_) async => http.Response(jsonEncode(body), 200),
          ),
        ),
      );
      addTearDown(repo.close);
      await expectLater(
        repo.uploadMenuPhoto(42, 307, photo),
        throwsFormatException,
      );
    });
  }
}
