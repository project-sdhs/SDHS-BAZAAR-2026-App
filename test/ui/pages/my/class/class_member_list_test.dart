import 'dart:async';
import 'dart:convert';

import 'package:bazaar_app/ui/components/basic/basic.dart';
import 'package:bazaar_app/ui/components/buttons/buttons.dart';
import 'package:bazaar_app/ui/pages/my/class/class_members_page.dart';
import 'package:bazaar_app/ui/pages/my/class/widgets/class_member_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../../../support/class_fixtures.dart';
import '../../../../support/pump_with_scale.dart';

/// 받은 POST 요청을 기록하고, 바뀐 사람을 돌려주는 가짜 서버.
class _Server {
  final posts = <(String, String)>[];
  http.Response? failure;
  Completer<void>? gate;
  var loads = 0;

  Future<http.Response> handle(http.Request request) async {
    if (request.method == 'GET') {
      loads++;
      return jsonResponse(rosterJson());
    }
    posts.add((request.url.path, request.body));
    await gate?.future;
    if (failure case final response?) return response;
    final userId = int.parse(request.url.pathSegments[3]);
    if (request.url.path.endsWith('/verify')) {
      return jsonResponse(memberJson(userId, '정하늘', 'student'));
    }
    final role = (jsonDecode(request.body) as Map)['role'] as String;
    return jsonResponse(memberJson(userId, userId == 16 ? '최유진' : '박도현', role));
  }
}

Future<void> _pump(
  WidgetTester tester,
  _Server server, {
  bool canManageCashier = true,
}) async {
  await tester.binding.setSurfaceSize(const Size(390, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    classApp(
      classRepository(server.handle),
      ClassMembersPage(classId: 8, canManageCashier: canManageCashier),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _inRow(String name, String text) => find.descendant(
  of: find.ancestor(of: find.text(name), matching: find.byType(ClassMemberRow)),
  matching: find.text(text),
);

Future<void> _confirm(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(AlertDialog), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('인원마다 역할 · 학번과 알맞은 버튼을 보여 준다', (tester) async {
    await _pump(tester, _Server());

    expect(find.byType(ClassMemberRow), findsNWidgets(6));
    expect(_inRow('이재원', '반장 · 2205'), findsOneWidget);
    expect(_inRow('박도현', '캐셔 해제'), findsOneWidget);
    expect(_inRow('최유진', '캐셔 지정'), findsOneWidget);
    expect(_inRow('정하늘', '미확인 · 2221'), findsOneWidget);
    expect(_inRow('정하늘', '학생 확인'), findsOneWidget);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('이재원'),
          matching: find.byType(ClassMemberRow),
        ),
        matching: find.byType(AppButton),
      ),
      findsNothing,
    );
  });

  testWidgets('줄 높이 68 · 원 48 · 버튼 높이 38 (디자인)', (tester) async {
    await _pump(tester, _Server());
    expect(tester.getSize(find.byType(ClassMemberRow).first).height, 68);
    expect(tester.getSize(find.byType(AppAvatar).first), const Size(48, 48));
    expect(tester.getSize(find.byType(AppButton).first).height, 38);
  });

  testWidgets('칩 끝에서 첫 원까지 26 (디자인)', (tester) async {
    await _pump(tester, _Server());
    final chip = tester.getRect(find.byType(AppChip).first);
    final avatar = tester.getRect(find.byType(AppAvatar).first);
    expect(avatar.top - chip.bottom, 26);
  });

  testWidgets('반장이 아니면 캐셔 버튼은 없고 학생 확인만 있다', (tester) async {
    await _pump(tester, _Server(), canManageCashier: false);
    expect(find.text('캐셔 지정'), findsNothing);
    expect(find.text('캐셔 해제'), findsNothing);
    expect(find.text('학생 확인'), findsNWidgets(2));
  });

  testWidgets('확인 창에서 취소하면 아무것도 보내지 않는다', (tester) async {
    final server = _Server();
    await _pump(tester, server);

    await tester.tap(_inRow('최유진', '캐셔 지정'));
    await tester.pumpAndSettle();
    expect(find.text('캐셔로 지정할까요?'), findsOneWidget);
    await _confirm(tester, '취소');

    expect(server.posts, isEmpty);
  });

  testWidgets('캐셔를 지정하면 서버에 보내고 줄 · 요약 · 칩이 바뀐다', (tester) async {
    final server = _Server();
    await _pump(tester, server);

    await tester.tap(_inRow('최유진', '캐셔 지정'));
    await tester.pumpAndSettle();
    await _confirm(tester, '지정');

    expect(server.posts, [
      ('/classes/8/members/16/role', '{"role":"cashier"}'),
    ]);
    expect(_inRow('최유진', '캐셔 해제'), findsOneWidget);
    expect(find.text('캐셔 3'), findsOneWidget);
    expect(find.text('최유진 학생을 캐셔로 지정했어요'), findsOneWidget);
  });

  testWidgets('캐셔를 해제하면 student 로 보낸다', (tester) async {
    final server = _Server();
    await _pump(tester, server);

    await tester.tap(_inRow('박도현', '캐셔 해제'));
    await tester.pumpAndSettle();
    await _confirm(tester, '해제');

    expect(server.posts.single.$2, '{"role":"student"}');
    expect(find.text('캐셔 1'), findsOneWidget);
  });

  testWidgets('학생 확인을 하면 확인 인원이 늘고 미확인이 준다', (tester) async {
    final server = _Server();
    await _pump(tester, server);

    await tester.tap(_inRow('정하늘', '학생 확인'));
    await tester.pumpAndSettle();
    await _confirm(tester, '확인');

    expect(server.posts.single.$1, '/classes/8/members/21/verify');
    expect(find.text('6명 중 5명이 확인됐어요'), findsOneWidget);
    expect(find.text('미확인 1'), findsOneWidget);
  });

  testWidgets('보내는 중에는 그 버튼을 다시 누를 수 없다', (tester) async {
    final server = _Server()..gate = Completer<void>();
    await _pump(tester, server);

    await tester.tap(_inRow('최유진', '캐셔 지정'));
    await tester.pumpAndSettle();
    await _confirm(tester, '지정');

    await tester.tap(_inRow('최유진', '캐셔 지정'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(server.posts, hasLength(1));

    server.gate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('실패하면 서버 문구를 알리고 줄은 그대로 둔다 (409 면 다시 읽음)', (tester) async {
    final server = _Server()
      ..failure = jsonResponse({
        'code': 'CONFLICT',
        'message': '이미 바뀌었어요',
      }, 409);
    await _pump(tester, server);

    await tester.tap(_inRow('최유진', '캐셔 지정'));
    await tester.pumpAndSettle();
    await _confirm(tester, '지정');

    expect(find.text('이미 바뀌었어요'), findsOneWidget);
    expect(_inRow('최유진', '캐셔 지정'), findsOneWidget);
    expect(server.loads, 2);
  });

  testWidgets('칩을 누르면 해당 인원만 보인다', (tester) async {
    await _pump(tester, _Server());

    await tester.tap(find.text('미확인 2'));
    await tester.pumpAndSettle();
    expect(find.byType(ClassMemberRow), findsNWidgets(2));

    await tester.tap(find.text('캐셔 2'));
    await tester.pumpAndSettle();
    expect(find.byType(ClassMemberRow), findsNWidgets(2));
    expect(find.text('박도현'), findsOneWidget);
  });

  for (final scale in kTextScales) {
    testWidgets('글자 $scale 배 · 너비 320 에서 화면이 넘치지 않는다', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        classApp(
          classRepository(_Server().handle),
          const ClassMembersPage(classId: 8, canManageCashier: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
