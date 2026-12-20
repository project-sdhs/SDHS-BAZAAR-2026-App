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
          ? await repo.updateSale(23, 304, body: body)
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
        repo.updateSale(23, 304, body: {'onSale': false}),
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
}
