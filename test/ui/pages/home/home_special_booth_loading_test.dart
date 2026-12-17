import 'dart:async';
import 'dart:convert';

import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/repositories/booth_repository.dart';
import 'package:bazaar_app/ui/components/booth_view/booth_views.dart';
import 'package:bazaar_app/ui/pages/home/home_page.dart';
import 'package:bazaar_app/ui/pages/home/home_special_booth_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

List<Map<String, Object?>> data({int menuCount = 9, int price = 2000}) => [
  {
    'id': 7,
    'name': '일반 떡볶이',
    'category': '분식',
    'type': 'normal',
    'status': 'open',
    'menuCount': 3,
    'minPrice': 1500,
  },
  {
    'id': 101,
    'name': '학생회 굿즈샵',
    'category': '굿즈',
    'type': 'special',
    'status': 'open',
    'menuCount': menuCount,
    'minPrice': price,
    'location': {'label': '본관 1층 로비'},
  },
  {
    'id': 102,
    'name': '학부모회 커피트럭',
    'category': '음료',
    'type': 'special',
    'status': 'open',
    'menuCount': 5,
    'minPrice': 1500,
  },
];
http.Response json(Object value, [int status = 200]) => http.Response(
  jsonEncode(value),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

BoothRepository repository(Future<http.Response> Function() load) =>
    BoothRepository(
      ApiClient(
        baseUrl: 'http://test',
        httpClient: MockClient((request) async {
          if (request.url.path == '/booths/popular') {
            return json({'baseTime': '2026-12-17T03:37:00Z', 'items': []});
          }
          expect(request.url.path, '/booths');
          if (request.url.queryParameters['status'] == 'open') {
            return json({'items': []});
          }
          expect(request.url.queryParameters['sort'], 'grade');
          return load();
        }),
      ),
    );
Future<void> mount(WidgetTester tester, BoothRepository repo) async {
  await tester.pumpWidget(
    Provider<BoothRepository>.value(
      value: repo,
      child: const MaterialApp(home: HomePage()),
    ),
  );
  await tester.pumpAndSettle();
}

final sectionFinder = find.byType(HomeSpecialBoothsSection);
Finder textInSection(String text) =>
    find.descendant(of: sectionFinder, matching: find.text(text));

void main() {
  testWidgets('서버 전체 목록에서 special만 표시하고 ID·메뉴 수·가격·위치를 전달한다', (tester) async {
    final response = Completer<http.Response>();
    var requests = 0;
    final repo = repository(() {
      requests++;
      return response.future;
    });
    addTearDown(repo.close);
    await mount(tester, repo);
    expect(textInSection('특별 부스를 불러오는 중이에요'), findsOneWidget);
    response.complete(json({'items': data()}));
    await tester.pumpAndSettle();
    final section = tester.widget<HomeSpecialBoothsSection>(sectionFinder);
    expect(section.booths.map((b) => b.boothId), [101, 102]);
    expect(section.booths.first.menuCount, 9);
    expect(section.booths.first.minPrice, 2000);
    expect(section.booths.first.locationLabel, '본관 1층 로비');
    expect(textInSection('일반 떡볶이'), findsNothing);
    expect(
      find.descendant(of: sectionFinder, matching: find.byType(BoothView)),
      findsNWidgets(2),
    );
    expect(requests, 1);
  });

  testWidgets('서버 실패 후 다시 시도하고 당겨서 최신 메뉴 수와 가격을 갱신한다', (tester) async {
    var requests = 0;
    final repo = repository(() async {
      requests++;
      if (requests == 1) return json({'message': '오프라인'}, 500);
      return json({
        'items': data(
          menuCount: requests == 2 ? 9 : 12,
          price: requests == 2 ? 2000 : 2500,
        ),
      });
    });
    addTearDown(repo.close);
    await mount(tester, repo);
    expect(textInSection('특별 부스를 불러오지 못했어요'), findsOneWidget);
    await tester.tap(textInSection('다시 시도'));
    await tester.pumpAndSettle();
    expect(textInSection('메뉴 9개'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, 350));
    await tester.pumpAndSettle();
    final section = tester.widget<HomeSpecialBoothsSection>(sectionFinder);
    expect(section.booths.first.menuCount, 12);
    expect(section.booths.first.minPrice, 2500);
    expect(requests, 3);
  });

  testWidgets('특별 부스가 없으면 서버의 일반 부스를 대신 표시하지 않는다', (tester) async {
    final repo = repository(
      () async => json({
        'items': [data().first],
      }),
    );
    addTearDown(repo.close);
    await mount(tester, repo);
    expect(textInSection('아직 등록된 특별 부스가 없어요'), findsOneWidget);
    expect(
      find.descendant(of: sectionFinder, matching: find.byType(BoothView)),
      findsNothing,
    );
  });
}
