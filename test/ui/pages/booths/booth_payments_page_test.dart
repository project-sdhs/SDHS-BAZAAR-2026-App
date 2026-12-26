import 'dart:async';
import 'dart:convert';

import 'package:bazaar_app/app_providers.dart';
import 'package:bazaar_app/core/router/app_router.dart';
import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/core/utils/seoul_time.dart';
import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/repositories/booth_payment_repository.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_payment_list.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_payments_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../support/booth_live_fixtures.dart';
import '../../../support/booth_payment_fixtures.dart';
import '../../../support/fake_booth_repository.dart';
import '../../../support/fake_payment_repository.dart';

http.Response json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

class PaymentsServer {
  final day = seoulDay(DateTime.now());
  final cursors = <String?>[];
  final queries = <Map<String, String>>[];
  final paths = <String>[];
  bool failFirst = false;
  bool failMore = false;
  bool failCount = false;
  bool failSearch = false;
  Completer<http.Response>? pendingSearch;
  Completer<void>? waitForMore;

  Map<String, Object?> item(int no, int minute) => boothPaymentJson(
    no,
    paidAt: DateTime.utc(day.year, day.month, day.day, 1, minute),
    buyerMasked: '이**원',
  );

  Future<http.Response> call(http.Request request) async {
    expect(request.method, 'GET');
    paths.add(request.url.path);
    if (request.url.path.endsWith('/ops')) {
      if (failCount) {
        return json({'code': 'APP_NOT_OPEN', 'message': '요약 실패'}, 503);
      }
      return json(
        boothOpsJson(
          int.parse(request.url.path.split('/')[2]),
          paymentCount: 3,
        ),
      );
    }
    expect(request.url.path.endsWith('/payments'), isTrue);
    final cursor = request.url.queryParameters['cursor'];
    cursors.add(cursor);
    final query = Map<String, String>.from(request.url.queryParameters);
    queries.add(query);
    final no = query['no'];
    if (no != null) {
      expect(query, {'no': no}); // 검색 요청에는 일반 목록 커서를 섞지 않습니다.
      if (no == '29' && pendingSearch != null) return pendingSearch!.future;
      if (failSearch) {
        return json({'code': 'APP_NOT_OPEN', 'message': '검색 실패'}, 503);
      }
      final number = int.parse(no);
      return json({
        'items': [
          if ([31, 30, 29].contains(number)) item(number, 0),
        ],
        'nextCursor': null,
      });
    }
    if (cursor == null) {
      expect(request.url.queryParameters, isEmpty);
      if (failFirst) {
        return json({'code': 'APP_NOT_OPEN', 'message': '첫 조회 실패'}, 503);
      }
      // 30번의 시각이 더 늦어도 번호가 큰 31번이 먼저 표시되어야 합니다.
      return json({
        'items': [item(30, 1), item(31, 0)],
        'nextCursor': 'next:30+/=',
      });
    }
    expect(cursor, 'next:30+/=');
    if (waitForMore != null) await waitForMore!.future;
    if (failMore) {
      return json({'code': 'APP_NOT_OPEN', 'message': '다음 조회 실패'}, 503);
    }
    return json({
      'items': [item(30, 1), item(29, 0)],
      'nextCursor': null,
    });
  }
}

Future<void> mount(
  WidgetTester tester,
  PaymentsServer server, {
  String? location,
  double scale = 1,
}) async {
  final repository = BoothPaymentRepository(
    ApiClient(baseUrl: 'http://test', httpClient: MockClient(server.call)),
  );
  final live = QuietBoothLiveRepository(repository);
  addTearDown(live.close);
  final payments = FakePaymentRepository();
  final booths = FakeBoothRepository();
  final router = createAppRouter(initialLocation: location ?? Routes.my);
  addTearDown(repository.close);
  addTearDown(payments.close);
  addTearDown(booths.close);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    AppProviders(
      boothPaymentRepository: repository,
      boothLiveRepository: live,
      paymentRepository: payments,
      boothRepository: booths,
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> more(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('마이 진입·첫 HTTP 조회·번호 정렬·다음 커서·중복 제거·재진입을 연결한다', (tester) async {
    final server = PaymentsServer();
    await mount(tester, server);
    await more(tester, '부스 운영 · 결제 번호');
    expect(find.byType(BoothPaymentsPage), findsOneWidget);
    expect(server.paths, contains('/booths/23/payments'));
    expect(find.text('오늘 결제 3건'), findsOneWidget);
    expect(find.text('10:00 · 이**원'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('31')).dy,
      lessThan(tester.getTopLeft(find.text('30')).dy),
    );
    await more(tester, '더 보기');
    final list = tester.widget<BoothPaymentList>(find.byType(BoothPaymentList));
    expect(list.payments.map((item) => item.no).toSet(), {31, 30, 29});
    expect(list.payments.length, 3);
    expect(find.text('더 보기'), findsNothing);
    expect(server.cursors, [null, 'next:30+/=']);
    await tester.tap(find.byTooltip('뒤로가기'));
    await tester.pumpAndSettle();
    await more(tester, '부스 운영 · 결제 번호');
    expect(server.cursors, [null, 'next:30+/=', null]);
    expect(
      tester
          .widget<BoothPaymentList>(find.byType(BoothPaymentList))
          .payments
          .length,
      2,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('첫 HTTP 조회 실패를 재시도하고 계정 경로의 부스 ID로 요청한다', (tester) async {
    final server = PaymentsServer()..failFirst = true;
    await mount(tester, server, location: Routes.boothPayments(42));
    expect(find.text('결제 목록을 불러오지 못했어요'), findsOneWidget);
    expect(server.paths, contains('/booths/42/payments'));
    server.failFirst = false;
    await more(tester, '다시 시도');
    expect(server.cursors, [null, null]);
    expect(
      find.descendant(
        of: find.byType(BoothPaymentList),
        matching: find.text('31'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('다음 페이지 HTTP 실패는 기존 목록과 커서를 유지한 채 재시도한다', (tester) async {
    final server = PaymentsServer()..failMore = true;
    await mount(tester, server, location: Routes.boothPayments(23));
    await more(tester, '더 보기');
    expect(find.text('다음 결제를 불러오지 못했어요'), findsOneWidget);
    expect(
      tester
          .widget<BoothPaymentList>(find.byType(BoothPaymentList))
          .payments
          .length,
      2,
    );
    server.failMore = false;
    await more(tester, '다시 시도');
    expect(server.cursors, [null, 'next:30+/=', 'next:30+/=']);
    expect(
      tester
          .widget<BoothPaymentList>(find.byType(BoothPaymentList))
          .payments
          .length,
      3,
    );
    expect(find.text('다음 결제를 불러오지 못했어요'), findsNothing);
  });

  testWidgets('겹친 다음 페이지 요청을 하나만 보내고 로딩 중 기존 목록을 유지한다', (tester) async {
    final server = PaymentsServer()..waitForMore = Completer<void>();
    await mount(tester, server, location: Routes.boothPayments(23));
    final button = find.text('더 보기');
    await tester.ensureVisible(button);
    // 첫 프레임 갱신 전에 실제 버튼을 두 번 눌러 같은 커서의 중복 전송을 검사합니다.
    await tester.tap(button);
    await tester.tap(button);
    await tester.pump();
    expect(server.cursors, [null, 'next:30+/=']);
    final loading = tester.widget<BoothPaymentList>(
      find.byType(BoothPaymentList),
    );
    expect(loading.loadingMore, isTrue);
    expect(loading.payments.length, 2);
    server.waitForMore!.complete();
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<BoothPaymentList>(find.byType(BoothPaymentList))
          .payments
          .length,
      3,
    );
  });

  testWidgets('요약 실패로 목록을 숨기거나 부분 건수를 전체 건수로 표시하지 않는다', (tester) async {
    final server = PaymentsServer()..failCount = true;
    await mount(tester, server, location: Routes.boothPayments(23));
    expect(find.text('오늘 결제'), findsOneWidget);
    expect(find.text('오늘 결제 2건'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(BoothPaymentList),
        matching: find.text('31'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('잘못된 부스 ID는 결제 API를 호출하지 않는다', (tester) async {
    final server = PaymentsServer();
    await mount(tester, server, location: '/my/booth/invalid/payments');
    expect(server.paths, isEmpty);
    expect(find.byType(BoothPaymentsPage), findsNothing);
  });
  Future<void> search(WidgetTester tester, String value) async {
    await tester.enterText(find.byType(TextField), value);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
  }

  testWidgets('no 조건 한 번으로 검색하며 일반 다음 페이지 실패와 무관하고 방금을 붙이지 않는다', (
    tester,
  ) async {
    final server = PaymentsServer()..failMore = true;
    await mount(tester, server, location: Routes.boothPayments(23));
    await search(tester, '29');
    expect(server.queries, [
      <String, String>{},
      {'no': '29'},
    ]);
    expect(find.text('결제 번호 29'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BoothPaymentList),
        matching: find.text('29'),
      ),
      findsOneWidget,
    );
    expect(find.text('31'), findsNothing);
    expect(find.text('방금'), findsNothing);
    expect(find.text('검색 결과 1건'), findsOneWidget);
    await tester.tap(find.byTooltip('검색어 지우기'));
    await tester.pumpAndSettle();
    expect(find.text('오늘 결제 3건'), findsOneWidget);
    expect(server.queries, [
      <String, String>{},
      {'no': '29'},
      <String, String>{},
    ]);
    expect(
      find.descendant(
        of: find.byType(BoothPaymentList),
        matching: find.text('31'),
      ),
      findsOneWidget,
    );
    expect(find.text('방금'), findsOneWidget);
  });

  testWidgets('no 조건으로 조회한 빈 응답은 추가 페이지 없이 결과 없음을 표시한다', (tester) async {
    final server = PaymentsServer();
    await mount(tester, server, location: Routes.boothPayments(23));
    await search(tester, '1');
    expect(server.queries, [
      <String, String>{},
      {'no': '1'},
    ]);
    expect(find.text('오늘 결제에 1번이 없어요'), findsOneWidget);
    expect(find.text('31'), findsNothing);
  });

  testWidgets('검색 중 HTTP 실패는 결과 없음과 구별하고 같은 번호로 재시도한다', (tester) async {
    final server = PaymentsServer()..failSearch = true;
    await mount(tester, server, location: Routes.boothPayments(23));
    await search(tester, '29');
    expect(find.text('결제 번호를 검색하지 못했어요'), findsOneWidget);
    expect(find.text('오늘 결제에 29번이 없어요'), findsNothing);
    server.failSearch = false;
    await more(tester, '다시 시도');
    expect(
      find.descendant(
        of: find.byType(BoothPaymentList),
        matching: find.text('29'),
      ),
      findsOneWidget,
    );
    expect(find.text('결제 번호 29'), findsOneWidget);
    expect(server.queries, [
      <String, String>{},
      {'no': '29'},
      {'no': '29'},
    ]);
  });

  testWidgets('0은 조회하지 않고 빠르게 바꾼 검색은 마지막 번호만 조회한다', (tester) async {
    final server = PaymentsServer();
    await mount(tester, server, location: Routes.boothPayments(23));
    await search(tester, '0');
    expect(find.text('1 이상의 결제 번호를 입력해 주세요'), findsOneWidget);
    expect(server.cursors, [null]);
    await tester.enterText(find.byType(TextField), '2');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), '31');
    await tester.pump(const Duration(milliseconds: 301));
    await tester.pumpAndSettle();
    expect(server.queries, [
      <String, String>{},
      {'no': '31'},
    ]);
    expect(find.text('결제 번호 31'), findsOneWidget);
  });

  testWidgets('이전 검색의 지연 응답은 새 검색 결과를 덮어쓰지 않는다', (tester) async {
    final server = PaymentsServer()..pendingSearch = Completer<http.Response>();
    await mount(tester, server, location: Routes.boothPayments(23));
    await tester.enterText(find.byType(TextField), '29');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(server.queries, [
      <String, String>{},
      {'no': '29'},
    ]);
    await search(tester, '31');
    server.pendingSearch!.complete(
      json({
        'items': [server.item(29, 0)],
        'nextCursor': null,
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('결제 번호 31'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BoothPaymentList),
        matching: find.text('31'),
      ),
      findsOneWidget,
    );
    expect(find.text('29'), findsNothing);
  });
  testWidgets('좁은 화면·큰 글자·키보드에서도 입력과 오류가 넘치지 않는다', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await mount(
      tester,
      PaymentsServer(),
      location: Routes.boothPayments(23),
      scale: 2,
    );
    expect(find.text('결제 번호 검색'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await search(tester, '0');
    expect(tester.takeException(), isNull);
  });
  testWidgets('검색어를 지운 후 도착한 검색 오류는 전체 목록을 덮어쓰지 않는다', (tester) async {
    final server = PaymentsServer()..pendingSearch = Completer<http.Response>();
    await mount(tester, server, location: Routes.boothPayments(23));
    await tester.enterText(find.byType(TextField), '29');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(server.queries.last, {'no': '29'});
    await tester.tap(find.byTooltip('검색어 지우기'));
    await tester.pumpAndSettle();
    server.pendingSearch!.complete(
      json({'code': 'APP_NOT_OPEN', 'message': '늦은 검색 실패'}, 503),
    );
    await tester.pumpAndSettle();
    expect(find.text('오늘 결제 3건'), findsOneWidget);
    expect(find.text('결제 번호를 검색하지 못했어요'), findsNothing);
    expect(server.queries, [
      <String, String>{},
      {'no': '29'},
      <String, String>{},
    ]);
  });
}
