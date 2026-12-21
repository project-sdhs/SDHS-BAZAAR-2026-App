import 'dart:convert';

import 'package:bazaar_app/app_providers.dart';
import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/models/my_user.dart';
import 'package:bazaar_app/data/repositories/booth_menu_repository.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_operation_page.dart';
import 'package:bazaar_app/ui/pages/my/my_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../support/fake_payment_repository.dart';

void main() {
  for (final boothId in [23, 42]) {
    testWidgets('boothId:$boothId 사용자 응답으로 마이에서 진입해 해당 부스 메뉴를 조회한다', (
      tester,
    ) async {
      // mockStudent의 키를 재사용하지 않고 API 응답 모양을 직접 구성합니다.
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
      final menus = BoothMenuRepository(
        ApiClient(
          baseUrl: 'http://test',
          httpClient: MockClient((request) async {
            paths.add(request.url.path);
            expect(request.method, 'GET');
            expect(request.url.path, '/booths/$boothId/menus');
            return http.Response(
              jsonEncode({
                'items': [
                  {
                    'id': 304,
                    'name': '서버 메뉴 $boothId',
                    'price': 2000,
                    'onSale': true,
                    'sortOrder': 1,
                    'description': null,
                    'imageUrl': null,
                  },
                ],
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
            path: Routes.boothOperationPattern,
            builder: (context, state) => BoothOperationPage(
              boothId: int.parse(state.pathParameters['boothId']!),
              boothName: state.extra as String?,
            ),
          ),
        ],
      );
      addTearDown(menus.close);
      addTearDown(payments.close);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        AppProviders(
          boothMenuRepository: menus,
          paymentRepository: payments,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('부스 운영'), findsOneWidget);
      await tester.ensureVisible(find.text('부스 운영'));
      await tester.tap(find.text('부스 운영'));
      await tester.pumpAndSettle();
      expect(find.byType(BoothOperationPage), findsOneWidget);
      expect(paths, ['/booths/$boothId/menus']);
      expect(find.text('운영 부스 $boothId 운영'), findsOneWidget);
      expect(find.text('서버 메뉴 $boothId'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
