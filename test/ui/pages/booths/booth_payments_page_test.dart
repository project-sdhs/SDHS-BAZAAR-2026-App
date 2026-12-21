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
  final paths = <String>[];
  bool failFirst = false;
  bool failMore = false;
  bool failCount = false;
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
      return json({
        'today': {'paymentCount': 3},
      });
    }
    expect(request.url.path.endsWith('/payments'), isTrue);
    final cursor = request.url.queryParameters['cursor'];
    cursors.add(cursor);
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
}) async {
  final repository = BoothPaymentRepository(
    ApiClient(baseUrl: 'http://test', httpClient: MockClient(server.call)),
  );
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
      paymentRepository: payments,
      boothRepository: booths,
      child: MaterialApp.router(routerConfig: router),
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
    expect(find.text('31'), findsOneWidget);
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
    expect(find.text('31'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('잘못된 부스 ID는 결제 API를 호출하지 않는다', (tester) async {
    final server = PaymentsServer();
    await mount(tester, server, location: '/my/booth/invalid/payments');
    expect(server.paths, isEmpty);
    expect(find.byType(BoothPaymentsPage), findsNothing);
  });
}
