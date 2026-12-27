import 'dart:async';
import 'dart:convert';

import 'package:bazaar_app/app_providers.dart';
import 'package:bazaar_app/core/router/app_router.dart';
import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/repositories/booth_menu_repository.dart';
import 'package:bazaar_app/ui/components/credit_amount/credit_amount.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_operation_menu_list.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_operation_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../support/booth_live_fixtures.dart';
import '../../../support/fake_booth_repository.dart';
import '../../../support/fake_payment_repository.dart';

http.Response json(Object value, [int status = 200]) => http.Response(
  jsonEncode(value),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// 테스트 서버의 저장 상태는 화면이 없어져도 유지됩니다.
class MenuServer {
  Map<String, Object?> menu = {
    'id': 304,
    'name': '라무네',
    'price': 2000,
    'onSale': true,
    'sortOrder': 4,
    'description': null,
    'imageUrl': null,
  };
  final paths = <String>[];
  int getCalls = 0;
  int patchCalls = 0;
  bool getFails = false;
  bool patchFails = false;
  bool changeMetadata = false;
  Completer<void>? pending;

  Future<http.Response> call(http.Request request) async {
    paths.add(request.url.path);
    if (request.method == 'GET' && request.url.path.endsWith('/menus')) {
      getCalls++;
      expect(request.url.queryParameters, isEmpty);
      if (getFails) {
        return json({
          'code': 'APP_NOT_OPEN',
          'message': '잠시 뒤에 다시 시도해 주세요',
        }, 503);
      }
      return json({
        'items': [menu],
      });
    }
    expect(request.method, 'PATCH');
    expect(request.url.path.endsWith('/menus/304/sale'), isTrue);
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    expect(body.keys, ['onSale']);
    expect(body['onSale'], isA<bool>());
    patchCalls++;
    if (patchFails) {
      return json({'code': 'APP_NOT_OPEN', 'message': '저장 실패'}, 503);
    }
    if (pending != null) await pending!.future;
    menu = {
      ...menu,
      'onSale': body['onSale'],
      if (changeMetadata) ...{'name': '서버 라무네', 'price': 2500},
    };
    return json(menu);
  }
}

Future<void> mount(
  WidgetTester tester,
  MenuServer server, {
  String? location,
}) async {
  final repository = BoothMenuRepository(
    ApiClient(baseUrl: 'http://test', httpClient: MockClient(server.call)),
  );
  final ops = fakeOpsRepository();
  final live = QuietBoothLiveRepository(ops);
  addTearDown(ops.close);
  addTearDown(live.close);
  final payment = FakePaymentRepository();
  final booths = FakeBoothRepository();
  final router = createAppRouter(initialLocation: location ?? Routes.my);
  addTearDown(repository.close);
  addTearDown(payment.close);
  addTearDown(booths.close);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    AppProviders(
      boothMenuRepository: repository,
      boothLiveRepository: live,
      paymentRepository: payment,
      boothRepository: booths,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester) async {
  await tester.ensureVisible(find.text('부스 운영'));
  await tester.tap(find.text('부스 운영'));
  await tester.pumpAndSettle();
}

Finder get saleSwitch => find.descendant(
  of: find.byType(BoothOperationMenuList),
  matching: find.byType(CupertinoSwitch),
);

void main() {
  testWidgets('마이에서 서버 메뉴 조회·저장 후 재진입해도 저장된 품절 상태를 읽는다', (tester) async {
    final server = MenuServer()..changeMetadata = true;
    await mount(tester, server);
    await enter(tester);
    expect(find.byType(BoothOperationPage), findsOneWidget);
    expect(server.paths, ['/booths/23/menus']);
    expect(find.text('라무네'), findsOneWidget);
    await tester.tap(saleSwitch);
    await tester.pumpAndSettle();
    expect(server.patchCalls, 1);
    expect(server.paths, contains('/booths/23/menus/304/sale'));
    expect(server.paths.last, '/booths/23/menus');
    expect(tester.widget<CupertinoSwitch>(saleSwitch).value, isFalse);
    expect(find.text('서버 라무네'), findsOneWidget);
    final amount = tester.widget<AppCreditAmount>(
      find.descendant(
        of: find.byType(BoothOperationMenuList),
        matching: find.byType(AppCreditAmount),
      ),
    );
    expect(amount.amount, 2500);
    await tester.tap(find.byTooltip('뒤로가기'));
    await tester.pumpAndSettle();
    expect(find.byType(BoothOperationPage), findsNothing);
    await enter(tester);
    expect(server.getCalls, 3);
    expect(tester.widget<CupertinoSwitch>(saleSwitch).value, isFalse);
    expect(find.text('품절'), findsOneWidget);
  });

  testWidgets('HTTP 저장 실패 시 이전 값을 유지하고 같은 스위치로 재시도한다', (tester) async {
    final server = MenuServer()..patchFails = true;
    await mount(tester, server, location: Routes.boothOperation(23));
    await tester.tap(saleSwitch);
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoSwitch>(saleSwitch).value, isTrue);
    expect(server.menu['onSale'], isTrue);
    expect(find.text('판매 상태를 바꾸지 못했어요. 다시 시도해 주세요.'), findsOneWidget);
    server.patchFails = false;
    await tester.tap(saleSwitch);
    await tester.pumpAndSettle();
    expect(server.patchCalls, 2);
    expect(tester.widget<CupertinoSwitch>(saleSwitch).value, isFalse);
    expect(server.menu['onSale'], isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HTTP 최초 조회 실패도 다시 시도로 복구하며 추가·수정 버튼이 활성화된다', (tester) async {
    final server = MenuServer()..getFails = true;
    await mount(tester, server, location: Routes.boothOperation(23));
    expect(find.text('메뉴를 불러오지 못했어요'), findsOneWidget);
    server.getFails = false;
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(server.getCalls, 2);
    expect(find.text('라무네'), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(find.byKey(const ValueKey('booth-menu-add')))
          .onPressed,
      isNotNull,
    );
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
  });

  testWidgets('직접 진입한 경로의 부스 ID를 사용하고 저장 중 HTTP 중복 요청을 막는다', (tester) async {
    final server = MenuServer()..pending = Completer<void>();
    await mount(tester, server, location: Routes.boothOperation(42));
    expect(server.paths.single, '/booths/42/menus');
    await tester.tap(saleSwitch);
    await tester.pump();
    expect(server.patchCalls, 1);
    expect(server.paths.last, '/booths/42/menus/304/sale');
    expect(tester.widget<CupertinoSwitch>(saleSwitch).onChanged, isNull);
    expect(tester.widget<CupertinoSwitch>(saleSwitch).value, isTrue);
    server.pending!.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoSwitch>(saleSwitch).value, isFalse);
  });

  testWidgets('잘못된 부스 경로는 메뉴 API를 호출하지 않는다', (tester) async {
    final server = MenuServer();
    await mount(tester, server, location: '/my/booth/not-an-id');
    expect(find.byType(BoothOperationPage), findsNothing);
    expect(server.getCalls, 0);
    expect(tester.takeException(), isNull);
  });
}
