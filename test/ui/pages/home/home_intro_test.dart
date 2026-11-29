import 'dart:async';

import 'package:bazaar_app/data/repositories/booth_repository.dart';
import 'package:bazaar_app/ui/components/basic/app_skeleton.dart';
import 'package:bazaar_app/ui/pages/home/home_intro.dart';
import 'package:bazaar_app/ui/pages/home/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../../support/fake_booth_repository.dart';

void main() {
  testWidgets('응답 전에는 제목 대신 스켈레톤을 표시한다', (tester) async {
    final response = Completer<int>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: HomeIntro(openBoothCount: response.future)),
      ),
    );
    expect(find.byType(AppSkeleton), findsOneWidget);
    expect(find.text('오늘 열린 부스 확인 중'), findsNothing);
    response.complete(12);
    await tester.pumpAndSettle();
    expect(find.text('오늘 열린 부스 12곳'), findsOneWidget);
    expect(find.byType(AppSkeleton), findsNothing);
  });

  testWidgets('0곳과 실패 상태를 표시한다', (tester) async {
    final response = Completer<int>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: HomeIntro(openBoothCount: Future.value(0))),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('오늘 열린 부스 0곳'), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: HomeIntro(openBoothCount: response.future)),
      ),
    );
    expect(find.byType(AppSkeleton), findsOneWidget);
    expect(find.text('오늘 열린 부스 0곳'), findsNothing);
    response.completeError(Exception('오프라인'));
    await tester.pumpAndSettle();
    expect(find.text('부스 정보를 불러오지 못했어요'), findsOneWidget);
  });

  for (final scale in [1.0, 1.15, 1.3, 2.0]) {
    testWidgets('글자 배율 $scale 에서 성공·실패 문장이 넘치지 않는다', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final fail in [false, true]) {
        final response = Completer<int>();
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(body: HomeIntro(openBoothCount: response.future)),
          ),
        );
        if (fail) {
          response.completeError(Exception('오프라인'));
        } else {
          response.complete(12);
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final intro = tester.getRect(find.byType(HomeIntro));
        final description = tester.getRect(find.text('지금 가장 붐비는 곳부터 보여드려요'));
        expect(intro.bottom - description.bottom, closeTo(24, 0.1));
      }
    });
  }

  testWidgets('실패 후 당겨서 재시도하고 갱신된 개수를 표시한다', (tester) async {
    var requests = 0;
    final repo = FakeBoothRepository(
      openCount: () async {
        requests++;
        if (requests == 1) throw Exception('오프라인');
        return requests == 2 ? 12 : 3;
      },
    );
    addTearDown(repo.close);
    await tester.pumpWidget(
      Provider<BoothRepository>.value(
        value: repo,
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('부스 정보를 불러오지 못했어요'), findsOneWidget);
    for (final count in [12, 3]) {
      await tester.drag(find.byType(ListView), const Offset(0, 350));
      await tester.pumpAndSettle();
      expect(find.text('오늘 열린 부스 $count곳'), findsOneWidget);
    }
    expect(requests, 3);
  });
}
