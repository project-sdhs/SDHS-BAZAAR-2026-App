import 'package:go_router/go_router.dart';

import 'dart:async';
import 'dart:convert';

import 'package:bazaar_app/core/theme/app_theme.dart';
import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/models/menu_draft.dart';
import 'package:bazaar_app/data/repositories/booth_menu_repository.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_operation_page.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_operation_menu_list.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_menu_editor_sheet.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import '../../../support/menu_photo_fixture.dart';
import '../../../support/booth_live_fixtures.dart';

import 'package:bazaar_app/data/repositories/booth_live_repository.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_live_scope.dart';

http.Response response(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

class EditorServer {
  final menus = <Map<String, Object?>>[
    {
      'id': 301,
      'name': '타코야끼 8알',
      'price': 3000,
      'description': '소스 3종 중 선택',
      'onSale': true,
      'sortOrder': 1,
      'imageUrl': null,
    },
  ];
  final requests = <String>[];
  int creates = 0;
  int updates = 0;
  int uploads = 0;
  bool failSave = false;
  bool failUpload = false;
  bool normalize = false;
  Completer<void>? pendingSave;
  Completer<void>? pendingRead;

  Future<http.Response> call(http.Request request) async {
    final path = request.url.path;
    requests.add('${request.method} $path');
    if (request.method == 'GET') {
      expect(path, endsWith('/menus'));
      final snapshot = response({'items': menus});
      final delayed = pendingRead;
      pendingRead = null;
      if (delayed != null) await delayed.future;
      return snapshot;
    }
    if (path.endsWith('/image')) {
      uploads++;
      expect(request.method, 'POST');
      expect(
        request.headers['content-type'],
        startsWith('multipart/form-data; boundary='),
      );
      expect(
        latin1.decode(request.bodyBytes).toLowerCase(),
        contains('name="file"; filename="menu.png"'),
      );
      if (failUpload) {
        return response({'code': 'APP_NOT_OPEN', 'message': '사진 업로드 실패'}, 503);
      }
      final id = int.parse(path.split('/')[4]);
      final record = menus.singleWhere((menu) => menu['id'] == id);
      record['imageUrl'] = '/files/menus/$id-server.webp';
      return response({'imageUrl': record['imageUrl']});
    }
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    expect(body.keys.toSet(), {'name', 'price', 'description', 'onSale'});
    if (request.method == 'POST') {
      creates++;
    } else {
      updates++;
    }
    if (pendingSave != null) await pendingSave!.future;
    if (failSave) {
      return response({
        'code': 'VALIDATION_FAILED',
        'message': '메뉴를 저장하지 못했어요',
      }, 400);
    }
    if (request.method == 'POST') {
      final record = <String, Object?>{
        'id': 307,
        'sortOrder': 2,
        'imageUrl': null,
        ...body,
      };
      if (normalize) record['name'] = '서버가 확정한 메뉴';
      menus.add(record);
      return response(record, 201);
    }
    expect(request.method, 'PATCH');
    final id = int.parse(path.split('/').last);
    final record = menus.singleWhere((menu) => menu['id'] == id);
    record.addAll(body);
    if (normalize) record['name'] = '서버가 확정한 메뉴';
    return response(record);
  }
}

Future<void> mount(
  WidgetTester tester,
  EditorServer server, {
  int boothId = 42,
  Future<MenuPhoto?> Function()? pick,
  Key? pageKey,
  bool realtime = false,
}) async {
  final repo = BoothMenuRepository(
    ApiClient(baseUrl: 'http://test', httpClient: MockClient(server.call)),
  );
  addTearDown(repo.close);
  final ops = fakeOpsRepository();
  final live = QuietBoothLiveRepository(ops);
  addTearDown(ops.close);
  addTearDown(live.close);
  final observer = RouteObserver<PageRoute<dynamic>>();
  final router = GoRouter(
    observers: [observer],
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) {
          final page = BoothOperationPage(
            key: pageKey,
            boothId: boothId,
            onPickPhoto: pick,
          );
          return MultiProvider(
            providers: [
              Provider<BoothMenuRepository>.value(value: repo),
              Provider<BoothLiveRepository>.value(value: live),
            ],
            child: realtime
                ? BoothLiveScope(
                    boothId: boothId,
                    observer: observer,
                    child: page,
                  )
                : page,
          );
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
  await tester.pumpAndSettle();
}

Future<void> edit(WidgetTester tester) async {
  await tester.tap(find.text('타코야끼 8알'));
  await tester.pumpAndSettle();
  expect(find.byType(BoothMenuEditorSheet), findsOneWidget);
}

Future<void> save(WidgetTester tester) async {
  await tester.ensureVisible(find.text('저장하기'));
  await tester.tap(find.text('저장하기'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('APP-74+75: 사진 선택으로 백그라운드 복귀 후에도 입력을 유지하고 사진을 저장한다', (
    tester,
  ) async {
    final photo = await menuTestPhoto();
    final server = EditorServer();
    await mount(
      tester,
      server,
      realtime: true,
      pick: () async {
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
        return photo;
      },
    );
    await edit(tester);
    await tester.enterText(
      find.byKey(const ValueKey('menu-name')),
      '직접 편집한 메뉴',
    );
    server.menus.first['name'] = '다른 운영진의 메뉴';
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('menu-name')))
          .controller!
          .text,
      '직접 편집한 메뉴',
    );
    await tester.ensureVisible(find.text('사진 바꾸기'));
    await tester.tap(find.text('사진 바꾸기'));
    await tester.pumpAndSettle();
    await save(tester);
    expect(server.updates, 1);
    expect(server.uploads, 1);
    expect(find.byType(BoothMenuEditorSheet), findsNothing);
    final menu = tester
        .widget<BoothOperationMenuList>(find.byType(BoothOperationMenuList))
        .menus
        .single;
    expect(menu.name, '직접 편집한 메뉴');
    expect(menu.imageUrl, '/files/menus/301-server.webp');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('APP-74+75: 저장 전의 지연 자동 조회는 저장 결과를 덮어쓰지 않는다', (tester) async {
    final server = EditorServer();
    await mount(tester, server, realtime: true);
    final staleRead = Completer<void>();
    server.pendingRead = staleRead;
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(server.pendingRead, isNull);
    await edit(tester);
    await tester.enterText(
      find.byKey(const ValueKey('menu-name')),
      '저장한 최신 메뉴',
    );
    server.pendingSave = Completer<void>();
    await tester.ensureVisible(find.text('저장하기'));
    await tester.tap(find.text('저장하기'));
    await tester.pump();
    final reads = server.requests.where((r) => r.startsWith('GET')).length;
    staleRead.complete();
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(server.requests.where((r) => r.startsWith('GET')).length, reads);
    server.pendingSave!.complete();
    await tester.pumpAndSettle();
    expect(find.text('저장한 최신 메뉴'), findsOneWidget);
    expect(server.menus.single['name'], '저장한 최신 메뉴');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('실제 운영 화면에서 메뉴 추가 POST를 보내고 서버 응답으로 표시한다', (tester) async {
    final server = EditorServer()..normalize = true;
    await mount(tester, server);
    await tester.tap(find.byKey(const ValueKey('booth-menu-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('menu-name')), '새 메뉴');
    await tester.enterText(find.byKey(const ValueKey('menu-price')), '4200');
    await tester.enterText(
      find.byKey(const ValueKey('menu-description')),
      '소스 선택',
    );
    await save(tester);
    expect(server.creates, 1);
    expect(server.requests, contains('POST /booths/42/menus'));
    expect(find.text('서버가 확정한 메뉴'), findsOneWidget);
    expect(find.byType(BoothMenuEditorSheet), findsNothing);
  });

  testWidgets('수정 PATCH·사진 업로드 후 재진입해도 서버의 모든 메뉴 값을 읽는다', (tester) async {
    final photo = await menuTestPhoto();
    final server = EditorServer();
    await mount(tester, server, pick: () async => photo);
    await edit(tester);
    await tester.enterText(find.byKey(const ValueKey('menu-name')), '수정 메뉴');
    await tester.enterText(find.byKey(const ValueKey('menu-price')), '100000');
    await tester.enterText(
      find.byKey(const ValueKey('menu-description')),
      '새 설명',
    );
    final toggle = find.descendant(
      of: find.byType(BoothMenuEditorSheet),
      matching: find.byType(CupertinoSwitch),
    );
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.ensureVisible(find.text('사진 바꾸기'));
    await tester.tap(find.text('사진 바꾸기'));
    await tester.pumpAndSettle();
    await save(tester);
    expect(
      server.requests,
      containsAllInOrder([
        'PATCH /booths/42/menus/301',
        'POST /booths/42/menus/301/image',
      ]),
    );
    expect(server.creates, 0);
    await tester.pumpWidget(const SizedBox());
    await mount(tester, server);
    final menu = tester
        .widget<BoothOperationMenuList>(find.byType(BoothOperationMenuList))
        .menus
        .single;
    expect(menu.name, '수정 메뉴');
    expect(menu.price, 100000);
    expect(menu.description, '새 설명');
    expect(menu.onSale, isFalse);
    expect(menu.imageUrl, '/files/menus/301-server.webp');
    final image = tester.widget<Image>(find.byType(Image).first);
    expect(
      (image.image as NetworkImage).url,
      'http://test/files/menus/301-server.webp',
    );
  });

  testWidgets('사진 업로드 실패 후 입력을 바꿔 재시도해도 메뉴를 한 번만 생성한다', (tester) async {
    final photo = await menuTestPhoto();
    final server = EditorServer()..failUpload = true;
    await mount(tester, server, pick: () async => photo);
    await tester.tap(find.byKey(const ValueKey('booth-menu-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('menu-name')), '추가 메뉴');
    await tester.enterText(find.byKey(const ValueKey('menu-price')), '4200');
    await tester.tap(find.text('사진 바꾸기'));
    await tester.pumpAndSettle();
    await save(tester);
    expect(find.textContaining('메뉴 정보는 저장됐지만'), findsOneWidget);
    expect(find.byType(BoothMenuEditorSheet), findsOneWidget);
    expect(server.creates, 1);
    expect(server.uploads, 1);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('menu-price')))
          .controller!
          .text,
      '4,200',
    );
    await tester.enterText(find.byKey(const ValueKey('menu-name')), '재시도 메뉴');
    server.failUpload = false;
    await save(tester);
    expect(server.creates, 1);
    expect(server.updates, 1);
    expect(server.uploads, 2);
    expect(server.menus.length, 2);
    expect(server.requests, contains('PATCH /booths/42/menus/307'));
    expect(server.menus.last['name'], '재시도 메뉴');
    expect(server.menus.last['imageUrl'], '/files/menus/307-server.webp');
    expect(find.byType(BoothMenuEditorSheet), findsNothing);
  });

  testWidgets('메뉴 정보 저장 실패는 사진을 보내지 않고 입력을 유지해 재시도한다', (tester) async {
    final server = EditorServer()..failSave = true;
    await mount(tester, server);
    await edit(tester);
    await tester.enterText(find.byKey(const ValueKey('menu-name')), '바꾼 이름');
    await save(tester);
    expect(find.text('메뉴를 저장하지 못했어요'), findsOneWidget);
    expect(server.uploads, 0);
    expect(server.menus.single['name'], '타코야끼 8알');
    server.failSave = false;
    await save(tester);
    expect(server.updates, 2);
    expect(server.menus.single['name'], '바꾼 이름');
    expect(find.byType(BoothMenuEditorSheet), findsNothing);
  });
  testWidgets('부스가 바뀐 뒤 도착한 메뉴 저장 응답은 새 목록이나 사진 요청에 반영하지 않는다', (tester) async {
    final photo = await menuTestPhoto();
    final server = EditorServer()..pendingSave = Completer<void>();
    final booth = ValueNotifier(42);
    final repo = BoothMenuRepository(
      ApiClient(baseUrl: 'http://test', httpClient: MockClient(server.call)),
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Provider.value(
            value: repo,
            child: ValueListenableBuilder<int>(
              valueListenable: booth,
              builder: (_, id, _) => BoothOperationPage(
                boothId: id,
                onPickPhoto: () async => photo,
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(booth.dispose);
    addTearDown(repo.close);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await edit(tester);
    await tester.enterText(find.byKey(const ValueKey('menu-name')), '이전 부스 메뉴');
    await tester.tap(find.text('사진 바꾸기'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('저장하기'));
    await tester.tap(find.text('저장하기'));
    await tester.pump();
    expect(server.updates, 1);
    booth.value = 99;
    await tester.pump();
    await tester.pump();
    expect(server.requests, contains('GET /booths/99/menus'));
    server.pendingSave!.complete();
    await tester.pumpAndSettle();
    expect(server.uploads, 0);
    expect(find.text('부스 화면이 바뀌었어요. 시트를 닫고 다시 열어 주세요.'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('닫기'));
    await tester.tap(find.byTooltip('닫기'));
    await tester.pumpAndSettle();
    expect(find.byType(BoothMenuEditorSheet), findsNothing);
    final list = tester.widget<BoothOperationMenuList>(
      find.byType(BoothOperationMenuList),
    );
    expect(list.menus.single.name, '타코야끼 8알');
  });
}
