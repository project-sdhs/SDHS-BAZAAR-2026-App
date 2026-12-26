import 'dart:async';
import 'dart:convert';

import 'package:bazaar_app/app_providers.dart';
import 'package:bazaar_app/core/router/app_router.dart';
import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/core/utils/seoul_time.dart';
import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/repositories/booth_live_repository.dart';
import 'package:bazaar_app/data/repositories/booth_menu_repository.dart';
import 'package:bazaar_app/data/repositories/booth_payment_repository.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_operation_menu_list.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_payment_list.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_order_status_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../support/booth_live_fixtures.dart';
import '../../../support/booth_payment_fixtures.dart';
import '../../../support/fake_booth_repository.dart';
import '../../../support/fake_payment_repository.dart';

/// 실제 저장소와 ApiClient를 통과하는 HTTP/SSE 테스트 서버.
/// 아래 값의 변경은 다른 운영진이나 웹 관리자가 저장한 결과를 뜻합니다.
class OpsServer {
  final requests = <Uri>[];
  final methods = <String>[];
  final lastIds = <String?>[];
  final streams = <StreamController<List<int>>>[];
  final numbers = [31, 30, 29, 28];
  bool paused = false;
  bool failMenus = false;
  bool failPayments = false;
  int opsStatus = 200;
  int aborts = 0;
  int refunds = 0;
  Completer<void>? delayMenu;
  final menus = <Map<String, Object?>>[
    {
      'id': 304,
      'name': '라무네',
      'price': 2000,
      'onSale': true,
      'sortOrder': 1,
      'description': null,
      'imageUrl': null,
    },
  ];

  void event(String frame) => streams.last.add(utf8.encode(frame));
  void disconnect() => unawaited(streams.last.close());
  http.StreamedResponse json(Object body, [int status = 200]) =>
      http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode(body))),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  Future<http.StreamedResponse> call(
    http.BaseRequest request,
    http.ByteStream body,
  ) async {
    requests.add(request.url);
    methods.add(request.method);
    final path = request.url.path;
    if (path.endsWith('/stream')) {
      lastIds.add(request.headers['last-event-id']);
      final controller = StreamController<List<int>>();
      streams.add(controller);
      (request as http.Abortable).abortTrigger!.then((_) {
        aborts++;
        unawaited(controller.close());
      });
      controller.add(utf8.encode('retry: 3000\n\nid: boot-1\n\n'));
      return http.StreamedResponse(
        controller.stream,
        200,
        headers: {'content-type': 'text/event-stream'},
      );
    }
    final boothId = int.parse(path.split('/')[2]);
    if (path.endsWith('/ops') || path.endsWith('/ordering')) {
      if (opsStatus != 200) {
        return json({'code': 'FORBIDDEN', 'message': '권한 없음'}, opsStatus);
      }
      if (request.method == 'PATCH') {
        final input =
            jsonDecode(await body.bytesToString()) as Map<String, dynamic>;
        expect(input.keys, ['paused']);
        paused = input['paused'] as bool;
      }
      return json(
        boothOpsJson(
          boothId,
          paymentCount: numbers.length,
          amount: numbers.length * 7000,
          paused: paused,
          refundCount: refunds,
          refundAmount: refunds * 7000,
        ),
      );
    }
    if (path.endsWith('/menus')) {
      if (failMenus) {
        return json({'code': 'APP_NOT_OPEN', 'message': '조회 실패'}, 503);
      }
      final response = json({'items': menus});
      final delayed = delayMenu;
      delayMenu = null;
      if (delayed != null) await delayed.future;
      return response;
    }
    if (path.endsWith('/payments')) {
      if (failPayments) {
        return json({'code': 'APP_NOT_OPEN', 'message': '조회 실패'}, 503);
      }
      final no = int.tryParse(request.url.queryParameters['no'] ?? '');
      final cursor = request.url.queryParameters['cursor'];
      final remaining = numbers
          .where(
            (n) =>
                no == null ? cursor == null || n < int.parse(cursor) : n == no,
          )
          .toList();
      final page = no == null ? remaining.take(2).toList() : remaining;
      final day = seoulDay(DateTime.now());
      return json({
        'items': [
          for (final n in page)
            boothPaymentJson(
              n,
              paidAt: DateTime.utc(day.year, day.month, day.day, 1, n),
            ),
        ],
        'nextCursor': remaining.length > page.length ? '${page.last}' : null,
      });
    }
    return json({'code': 'NOT_FOUND', 'message': path}, 404);
  }
}

Future<GoRouter> mount(
  WidgetTester tester,
  OpsServer server, {
  bool payments = false,
}) async {
  final paymentRepo = BoothPaymentRepository(
    ApiClient(
      baseUrl: 'http://test',
      httpClient: MockClient.streaming(server.call),
    ),
  );
  final menuRepo = BoothMenuRepository(
    ApiClient(
      baseUrl: 'http://test',
      httpClient: MockClient.streaming(server.call),
    ),
  );
  final liveRepo = BoothLiveRepository(
    ApiClient(
      baseUrl: 'http://test',
      httpClient: MockClient.streaming(server.call),
    ),
    paymentRepo,
  );
  final paymentsFake = FakePaymentRepository();
  final boothsFake = FakeBoothRepository();
  final router = createAppRouter(
    initialLocation: payments
        ? Routes.boothPayments(23)
        : Routes.boothOperation(23),
  );
  addTearDown(() {
    router.dispose();
    liveRepo.close();
    paymentRepo.close();
    menuRepo.close();
    paymentsFake.close();
    boothsFake.close();
  });
  await tester.pumpWidget(
    AppProviders(
      boothPaymentRepository: paymentRepo,
      boothMenuRepository: menuRepo,
      boothLiveRepository: liveRepo,
      paymentRepository: paymentsFake,
      boothRepository: boothsFake,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

Future<void> tick(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

BoothPaymentList list(WidgetTester tester) =>
    tester.widget<BoothPaymentList>(find.byType(BoothPaymentList));
Future<void> finish(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  expect(tester.takeException(), isNull);
}

void main() {
  testWidgets('다른 운영진의 정지·품절·메뉴 추가와 가격 변경을 5초 후 반영한다', (tester) async {
    final server = OpsServer();
    await mount(tester, server);
    expect(find.text('주문 받는 중'), findsOneWidget);
    server.paused = true;
    server.menus[0] = {
      ...server.menus[0],
      'name': '새 라무네',
      'price': 2500,
      'onSale': false,
    };
    server.menus.add({
      ...server.menus[0],
      'id': 305,
      'name': '사이다',
      'onSale': true,
    });
    await tick(tester);
    expect(find.text('주문 멈춤'), findsOneWidget);
    final menus = tester
        .widget<BoothOperationMenuList>(find.byType(BoothOperationMenuList))
        .menus;
    expect(menus.map((m) => m.name), ['새 라무네', '사이다']);
    expect(menus.first.price, 2500);
    expect(menus.first.onSale, isFalse);
    expect(find.text('품절'), findsOneWidget);
    expect(server.methods.where((m) => m == 'PATCH'), isEmpty);
    await finish(tester);
  });

  testWidgets('웹 환불은 기존 결제를 제거하고 서버 건수·금액으로 갱신한다', (tester) async {
    final server = OpsServer();
    await mount(tester, server, payments: true);
    expect(list(tester).payments.map((p) => p.no), [31, 30]);
    server.numbers.remove(31);
    server.refunds++;
    await tick(tester);
    expect(list(tester).payments.map((p) => p.no), [30, 29]);
    expect(list(tester).totalCount, 3);
    final card = tester.widget<BoothOrderStatusCard>(
      find.byType(BoothOrderStatusCard),
    );
    expect(card.paymentCount, 3);
    expect(card.totalCredits, 21000);
    await finish(tester);
  });

  testWidgets('번호 검색 조건을 유지하고 검색한 결제가 환불되면 결과 없음을 표시한다', (tester) async {
    final server = OpsServer();
    await mount(tester, server, payments: true);
    await tester.enterText(find.byType(TextField), '30');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(list(tester).payments.single.no, 30);
    server.requests.clear();
    server.numbers.remove(30);
    await tick(tester);
    expect(list(tester).payments, isEmpty);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '30',
    );
    final queries = server.requests
        .where((u) => u.path.endsWith('/payments'))
        .toList();
    expect(queries, isNotEmpty);
    expect(
      queries.every(
        (u) =>
            u.queryParameters['no'] == '30' &&
            !u.queryParameters.containsKey('cursor'),
      ),
      isTrue,
    );
    await finish(tester);
  });

  testWidgets('더 본 페이지 범위를 갱신하며 아래 페이지의 환불도 제거한다', (tester) async {
    final server = OpsServer();
    await mount(tester, server, payments: true);
    await tester.ensureVisible(find.text('더 보기'));
    await tester.tap(find.text('더 보기'));
    await tester.pumpAndSettle();
    expect(list(tester).payments.length, 4);
    server.numbers.remove(29);
    await tick(tester);
    expect(list(tester).payments.map((p) => p.no), [31, 30, 28]);
    await finish(tester);
  });

  testWidgets('새 결제 SSE는 5초를 기다리지 않고 반영하고 재전송에도 중복되지 않는다', (tester) async {
    final server = OpsServer();
    await mount(tester, server, payments: true);
    server.numbers.insert(0, 32);
    server.event('id: boot-2\nevent: payment.created\ndata: {}\n\n');
    await tester.pumpAndSettle();
    expect(list(tester).payments.map((p) => p.no), [32, 31]);
    expect(list(tester).totalCount, 5);
    server.event('id: boot-2\nevent: payment.created\ndata: {}\n\n');
    await tester.pumpAndSettle();
    expect(list(tester).payments.length, 2);
    expect(list(tester).totalCount, 5);
    await finish(tester);
  });

  testWidgets('갱신 실패 때 기존 목록을 유지하고 다음 5초 조회에서 복구한다', (tester) async {
    final server = OpsServer();
    await mount(tester, server, payments: true);
    server.failPayments = true;
    await tick(tester);
    expect(list(tester).payments.map((p) => p.no), [31, 30]);
    expect(find.textContaining('최신 갱신에 실패'), findsOneWidget);
    server.failPayments = false;
    server.numbers.remove(31);
    await tick(tester);
    expect(list(tester).payments.map((p) => p.no), [30, 29]);
    expect(find.textContaining('최신 갱신에 실패'), findsNothing);
    await finish(tester);
  });

  testWidgets('백그라운드와 다른 페이지에서 연결·조회 중단 후 복귀 시 커서로 재연결한다', (tester) async {
    final server = OpsServer();
    final router = await mount(tester, server);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    final before = server.requests.length;
    await tick(tester);
    expect(server.requests.length, before);
    expect(server.aborts, 1);
    server.paused = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('주문 멈춤'), findsOneWidget);
    expect(server.lastIds, [null, 'boot-1']);
    unawaited(router.push(Routes.boothPayments(23)));
    await tester.pumpAndSettle();
    expect(server.aborts, 2);
    server.requests.clear();
    await tick(tester);
    // 가려진 메뉴 화면은 조회하지 않고 현재 결제 화면만 갱신합니다.
    expect(server.requests.where((u) => u.path.endsWith('/menus')), isEmpty);
    router.pop();
    await tester.pumpAndSettle();
    expect(server.requests.any((u) => u.path.endsWith('/menus')), isTrue);
    await finish(tester);
  });

  testWidgets('확인 창 중에도 다른 운영진의 정지를 반영하여 오래된 변경 요청을 막는다', (tester) async {
    final server = OpsServer();
    await mount(tester, server);
    await tester.tap(find.text('긴급 정지'));
    // 확인 창을 기다리는 카드의 진행 표시는 계속 애니메이션합니다.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(find.text('주문 접수를 정지할까요?'), findsOneWidget);
    final aborts = server.aborts;
    server.paused = true;
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(server.aborts, aborts);
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(server.methods.where((m) => m == 'PATCH'), isEmpty);
    expect(find.text('주문 멈춤'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('복귀 후 완료된 새 메뉴 조회를 이전 연결의 늦은 응답이 덮어쓰지 않는다', (tester) async {
    final server = OpsServer();
    await mount(tester, server);
    final delayed = Completer<void>();
    server.delayMenu = delayed;
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(server.delayMenu, isNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    server.menus[0] = {...server.menus[0], 'name': '복귀 후 메뉴'};
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('복귀 후 메뉴'), findsOneWidget);
    delayed.complete();
    await tester.pumpAndSettle();
    expect(find.text('복귀 후 메뉴'), findsOneWidget);
    expect(find.text('라무네'), findsNothing);
    await finish(tester);
  });

  testWidgets('권한 오류 후 비공개 데이터를 숨기고 요청을 멈춘다', (tester) async {
    final server = OpsServer();
    await mount(tester, server);
    server.opsStatus = 403;
    await tick(tester);
    expect(find.text('부스 접근을 확인해 주세요'), findsOneWidget);
    expect(find.text('라무네'), findsNothing);
    final before = server.requests.length;
    await tick(tester);
    expect(server.requests.length, before);
    await finish(tester);
  });
}
