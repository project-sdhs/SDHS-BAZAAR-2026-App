import 'dart:async';
import 'dart:convert';

import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/repositories/booth_repository.dart';
import 'package:bazaar_app/ui/components/booth_view/booth_views.dart';
import 'package:bazaar_app/ui/pages/booth_detail/booth_detail_page.dart';
import 'package:bazaar_app/ui/pages/home/home_busy_booths_section.dart';
import 'package:bazaar_app/ui/pages/home/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

const details = [
  {
    'id': 7,
    'name': '목록 이름',
    'category': '분식',
    'type': 'normal',
    'status': 'open',
    'menuCount': 3,
    'minPrice': 1500,
    'location': {'label': '본관 1층 로비'},
  },
  {
    'id': 23,
    'name': '목록 이름2',
    'category': '간식',
    'type': 'normal',
    'status': 'open',
    'menuCount': 2,
    'minPrice': 2000,
    'location': {'label': '신관 2층 복도'},
  },
];

Map<String, Object?> popular({
  int count = 8,
  String baseTime = '2026-12-17T03:37:00Z',
}) => {
  'baseTime': baseTime,
  'items': [
    {'rank': 2, 'boothId': 23, 'name': '서버 타코야끼', 'paymentCount': 5},
    {'rank': 1, 'boothId': 7, 'name': '서버 떡볶이', 'paymentCount': count},
  ],
};
http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

BoothRepository repository(
  Future<http.Response> Function() loadPopular, {
  void Function()? onDetails,
}) {
  return BoothRepository(
    ApiClient(
      baseUrl: 'http://test',
      httpClient: MockClient((request) async {
        if (request.url.path == '/booths/popular') return loadPopular();
        if (request.url.path == '/booths/featured') {
          return jsonResponse({'items': []});
        }
        expect(request.url.path, '/booths');
        if (request.url.queryParameters['status'] != 'open') onDetails?.call();
        return jsonResponse({'items': details});
      }),
    ),
  );
}

Future<void> mountHome(
  WidgetTester tester,
  BoothRepository repo, {
  GoRouter? router,
}) async {
  await tester.pumpWidget(
    Provider<BoothRepository>.value(
      value: repo,
      child: router == null
          ? const MaterialApp(home: HomePage())
          : MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('실제 API 경로의 인기 응답과 baseTime·부스 상세 정보를 함께 표시한다', (tester) async {
    var detailRequests = 0;
    final response = Completer<http.Response>();
    final repo = repository(
      () => response.future,
      onDetails: () => detailRequests++,
    );
    addTearDown(repo.close);
    await mountHome(tester, repo);
    expect(find.text('인기 부스를 불러오는 중이에요'), findsOneWidget);
    expect(find.textContaining(' 기준'), findsNothing);
    response.complete(jsonResponse(popular()));
    await tester.pumpAndSettle();
    final cards = tester
        .widgetList<BoothView>(
          find.descendant(
            of: find.byType(HomeBusyBoothsSection),
            matching: find.byType(BoothView),
          ),
        )
        .toList();
    expect(cards.map((b) => b.rank), [1, 2]);
    expect(cards.first.name, '서버 떡볶이');
    expect(cards.first.minPrice, 1500);
    expect(cards.first.category, '분식');
    expect(cards.first.locationLabel, '본관 1층 로비');
    expect(cards.first.trailingLabel, '주문 8');
    expect(find.text('12:37 기준'), findsOneWidget);
    expect(detailRequests, 1); // 스페셜 섹션과 부스 목록 요청을 공유합니다.
    await tester.pump(const Duration(minutes: 2));
    expect(find.text('12:37 기준'), findsOneWidget);
  });

  testWidgets('실패 후 당겨서 재조회하면 서버 주문 수와 기준 시각을 함께 갱신한다', (tester) async {
    var requests = 0;
    final repo = repository(() async {
      requests++;
      if (requests == 1) return jsonResponse({'message': '실패'}, 500);
      return jsonResponse(
        popular(
          count: requests == 2 ? 8 : 19,
          baseTime: requests == 2
              ? '2026-12-17T03:37:00Z'
              : '2026-12-17T04:05:00Z',
        ),
      );
    });
    addTearDown(repo.close);
    await mountHome(tester, repo);
    expect(find.text('인기 부스를 불러오지 못했어요'), findsOneWidget);
    expect(find.textContaining(' 기준'), findsNothing);
    for (final (count, time) in [(8, '12:37'), (19, '13:05')]) {
      await tester.drag(find.byType(ListView), const Offset(0, 350));
      await tester.pumpAndSettle();
      expect(find.text('주문 $count'), findsOneWidget);
      expect(find.text('$time 기준'), findsOneWidget);
    }
    expect(requests, 3);
  });

  testWidgets('빈 인기 응답은 고정 예시 없이 빈 안내를 표시한다', (tester) async {
    final repo = repository(
      () async =>
          jsonResponse({'baseTime': '2026-12-17T03:37:00Z', 'items': []}),
    );
    addTearDown(repo.close);
    await mountHome(tester, repo);
    expect(
      find.descendant(
        of: find.byType(HomeBusyBoothsSection),
        matching: find.text('아직 표시할 부스가 없어요'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(HomeBusyBoothsSection),
        matching: find.byType(BoothView),
      ),
      findsNothing,
    );
    expect(find.text('주문 128'), findsNothing);
  });

  testWidgets('인기 카드를 누르면 해당 부스 ID의 상세로 이동하고 홈으로 돌아온다', (tester) async {
    final repo = repository(() async => jsonResponse(popular()));
    final router = GoRouter(
      initialLocation: Routes.home,
      routes: [
        GoRoute(
          path: Routes.home,
          builder: (context, state) => const HomePage(),
        ),
        GoRoute(
          path: Routes.boothDetailPattern,
          builder: (context, state) =>
              BoothDetailPage(boothId: state.pathParameters['boothId']!),
        ),
      ],
    );
    addTearDown(repo.close);
    addTearDown(router.dispose);
    await mountHome(tester, repo, router: router);
    await tester.tap(find.text('서버 떡볶이'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<BoothDetailPage>(find.byType(BoothDetailPage)).boothId,
      '7',
    );
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('서버 떡볶이'), findsOneWidget);
  });
}
