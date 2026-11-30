import 'dart:async';

import 'package:bazaar_app/core/theme/app_colors.dart';
import 'package:bazaar_app/data/models/booth.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_order_status_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget buildCard({
  BoothStatus status = BoothStatus.open,
  bool orderingPaused = false,
  String? openTime,
  DateTime? pausedAt,
  Future<void> Function(bool)? onStatusChanged,
}) => MaterialApp(
  home: Scaffold(
    body: BoothOrderStatusCard(
      status: status,
      orderingPaused: orderingPaused,
      paymentCount: 31,
      totalCredits: 93400,
      openTime: openTime,
      pausedAt: pausedAt,
      onStatusChanged: onStatusChanged ?? (_) async {},
    ),
  ),
);

Future<void> openDialog(WidgetTester tester, String button) async {
  await tester.tap(find.text(button));
  // 처리 표시가 회전하므로 pumpAndSettle 대신 확인 창 전환만 기다립니다.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  for (final paused in [false, true]) {
    for (final status in [BoothStatus.closed, BoothStatus.preparing]) {
      testWidgets('서버 $status 는 orderingPaused=$paused 보다 우선한다', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildCard(status: status, orderingPaused: paused, openTime: '10:05'),
        );
        expect(
          find.text(status == BoothStatus.closed ? '오늘 마감' : '준비 중 · 10:05부터'),
          findsOneWidget,
        );
        expect(find.text('주문 멈춤'), findsNothing);
        expect(find.text('주문 받는 중'), findsNothing);
        expect(find.byType(TextButton), findsNothing);
      });
    }
  }

  testWidgets('openTime을 변환하지 않고 그대로 표시한다', (tester) async {
    await tester.pumpWidget(
      buildCard(status: BoothStatus.preparing, openTime: '10:00'),
    );
    expect(find.text('준비 중 · 10:00부터'), findsOneWidget);
    await tester.pumpWidget(buildCard(status: BoothStatus.preparing));
    expect(find.text('준비 중'), findsOneWidget);
    expect(find.textContaining('부터'), findsNothing);
  });

  testWidgets('서버 상태 갱신으로 주문 접수 표시를 갱신한다', (tester) async {
    await tester.pumpWidget(buildCard(status: BoothStatus.closed));
    await tester.pumpWidget(buildCard());
    expect(find.text('오늘 마감'), findsNothing);
    expect(find.text('주문 받는 중'), findsOneWidget);
    expect(find.text('긴급 정지'), findsOneWidget);
    final card = tester
        .widgetList<Container>(find.byType(Container))
        .where((c) => c.decoration is BoxDecoration)
        .first;
    expect((card.decoration! as BoxDecoration).color, AppColors.surface);
  });

  testWidgets('pausedAt은 기기 시간대 대신 서울 시각으로 표시한다', (tester) async {
    await tester.pumpWidget(
      buildCard(
        orderingPaused: true,
        pausedAt: DateTime.parse('2026-11-29T03:45:00Z'),
      ),
    );
    expect(find.text('주문 멈춤'), findsOneWidget);
    expect(find.text('다시 받기'), findsOneWidget);
    expect(find.textContaining('12:45부터'), findsOneWidget);
  });

  for (final alreadyPaused in [false, true]) {
    testWidgets('정지 상태 $alreadyPaused 에서 PATCH paused=${!alreadyPaused} 전달', (
      tester,
    ) async {
      final values = <bool>[];
      await tester.pumpWidget(
        buildCard(
          orderingPaused: alreadyPaused,
          onStatusChanged: (paused) async => values.add(paused),
        ),
      );
      await openDialog(tester, alreadyPaused ? '다시 받기' : '긴급 정지');
      expect(values, isEmpty);
      await tester.tap(find.text('확인'));
      await tester.pumpAndSettle();
      expect(values, [!alreadyPaused]);
      // 요청 성공만으로 내부 상태를 바꾸지 않고 서버 응답을 기다립니다.
      expect(find.text(alreadyPaused ? '주문 멈춤' : '주문 받는 중'), findsOneWidget);
    });
  }

  testWidgets('취소하면 요청하지 않는다', (tester) async {
    var requests = 0;
    await tester.pumpWidget(
      buildCard(
        onStatusChanged: (_) async {
          requests++;
        },
      ),
    );
    await openDialog(tester, '긴급 정지');
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(requests, 0);
  });

  for (final closed in [false, true]) {
    testWidgets('확인 중 서버 ${closed ? '마감' : '정지'} 갱신 시 요청하지 않는다', (
      tester,
    ) async {
      final changed = ValueNotifier(false);
      addTearDown(changed.dispose);
      var requests = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: changed,
              builder: (context, value, child) => BoothOrderStatusCard(
                status: closed && value ? BoothStatus.closed : BoothStatus.open,
                orderingPaused: !closed && value,
                paymentCount: 0,
                totalCredits: 0,
                onStatusChanged: (_) async {
                  requests++;
                },
              ),
            ),
          ),
        ),
      );
      await openDialog(tester, '긴급 정지');
      changed.value = true;
      await tester.pump();
      await tester.tap(find.text('확인'));
      await tester.pumpAndSettle();
      expect(requests, 0);
    });
  }

  testWidgets('처리 중 중복 요청을 막고 응답 pausedAt으로 다시 그린다', (tester) async {
    final response = Completer<void>();
    final pausedAt = ValueNotifier<DateTime?>(null);
    addTearDown(pausedAt.dispose);
    var requests = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<DateTime?>(
            valueListenable: pausedAt,
            builder: (context, value, child) => BoothOrderStatusCard(
              status: BoothStatus.open,
              orderingPaused: value != null,
              pausedAt: value,
              paymentCount: 0,
              totalCredits: 0,
              onStatusChanged: (paused) async {
                expect(paused, isTrue);
                requests++;
                await response.future;
                pausedAt.value = DateTime.parse('2026-11-29T03:45:00Z');
              },
            ),
          ),
        ),
      ),
    );
    await openDialog(tester, '긴급 정지');
    await tester.tap(find.text('확인'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester.widget<TextButton>(find.byType(TextButton)).onPressed,
      isNull,
    );
    expect(requests, 1);
    response.complete();
    await tester.pumpAndSettle();
    expect(find.text('주문 멈춤'), findsOneWidget);
    expect(find.textContaining('12:45부터'), findsOneWidget);
  });
}
