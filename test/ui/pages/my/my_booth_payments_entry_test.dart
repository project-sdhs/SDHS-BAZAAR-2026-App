import 'dart:convert';

import 'package:bazaar_app/app_providers.dart';
import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/core/utils/seoul_time.dart';
import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/models/my_user.dart';
import 'package:bazaar_app/data/repositories/booth_payment_repository.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_payments_page.dart';
import 'package:bazaar_app/ui/pages/my/my_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../support/booth_live_fixtures.dart';
import '../../../support/fake_payment_repository.dart';

void main() {
  for (final boothId in [23, 42]) {
    testWidgets('API의 boothId:$boothId로 마이→결제 번호→해당 부스 첫 결제를 조회한다', (
      tester,
    ) async {
      // 샘플의 id 키에 의존하지 않고 최신 사용자 응답 형태를 직접 만듭니다.
      final user = MyUser({
        'name': 'API 캐셔',
        'role': 'cashier',
        'accountType': 'student',
        'provider': 'school',
        'studentNo': '2205',
        'class': {'grade': 2, 'number': 3},
        'operatingBooths': [
          {'boothId': boothId, 'name': '운영 부스 $boothId', 'role': 'cashier'},
        ],
      });
      expect(user.canOperate, isTrue);
      final paths = <String>[];
      final day = seoulDay(DateTime.now());
      final repository = BoothPaymentRepository(
        ApiClient(
          baseUrl: 'http://test',
          httpClient: MockClient((request) async {
            paths.add(request.url.path);
            expect(request.method, 'GET');
            if (request.url.path == '/booths/$boothId/ops') {
              return http.Response(
                jsonEncode(boothOpsJson(boothId, paymentCount: 1)),
                200,
                headers: {'content-type': 'application/json; charset=utf-8'},
              );
            }
            expect(request.url.path, '/booths/$boothId/payments');
            expect(request.url.queryParameters, isEmpty);
            return http.Response(
              jsonEncode({
                'items': [
                  {
                    'id': 5821,
                    'no': 31,
                    'items': [
                      {'name': '서버 메뉴 $boothId', 'quantity': 1},
                    ],
                    'itemsSummary': '서버 메뉴 $boothId',
                    'total': 1500,
                    'paidAt': DateTime.utc(
                      day.year,
                      day.month,
                      day.day,
                      3,
                    ).toIso8601String(),
                    'buyerMasked': '김*연',
                  },
                ],
                'nextCursor': null,
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        ),
      );
      final payments = FakePaymentRepository();
      final router = GoRouter(
        initialLocation: Routes.my,
        routes: [
          GoRoute(
            path: Routes.my,
            builder: (context, state) => MyPage(user: user),
          ),
          GoRoute(
            path: Routes.boothPaymentsPattern,
            builder: (context, state) => BoothPaymentsPage(
              boothId: int.parse(state.pathParameters['boothId']!),
              boothName: state.extra as String?,
            ),
          ),
        ],
      );
      addTearDown(repository.close);
      addTearDown(payments.close);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        AppProviders(
          boothPaymentRepository: repository,
          paymentRepository: payments,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('부스 운영 · 결제 번호'), findsOneWidget);
      await tester.ensureVisible(find.text('부스 운영 · 결제 번호'));
      await tester.tap(find.text('부스 운영 · 결제 번호'));
      await tester.pumpAndSettle();
      expect(find.byType(BoothPaymentsPage), findsOneWidget);
      expect(paths.where((path) => path.endsWith('/payments')), [
        '/booths/$boothId/payments',
      ]);
      expect(paths, contains('/booths/$boothId/ops'));
      expect(find.text('운영 부스 $boothId 운영'), findsOneWidget);
      expect(find.text('서버 메뉴 $boothId'), findsOneWidget);
      expect(find.text('오늘 결제 1건'), findsOneWidget);
      expect(find.text('31'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
