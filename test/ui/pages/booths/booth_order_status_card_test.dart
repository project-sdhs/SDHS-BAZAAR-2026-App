import 'package:bazaar_app/core/theme/app_colors.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_order_status_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget buildCard({
  required BoothOrderStatus status,
  bool isClosed = false,
  bool isPublished = true,
  bool isWithinOperatingHours = true,
  DateTime? startsAt,
}) {
  return MaterialApp(
    home: Scaffold(
      body: BoothOrderStatusCard(
        status: status,
        paymentCount: 31,
        totalCredits: 93400,
        startsAt: startsAt,
        isClosed: isClosed,
        isPublished: isPublished,
        isWithinOperatingHours: isWithinOperatingHours,
        onStatusChanged: (_) async {},
      ),
    ),
  );
}

void main() {
  testWidgets('마감은 미공개·운영 시간 밖·주문 정지보다 우선한다', (tester) async {
    await tester.pumpWidget(
      buildCard(
        status: BoothOrderStatus.paused,
        isClosed: true,
        isPublished: false,
        isWithinOperatingHours: false,
        startsAt: DateTime(2026, 11, 29, 10),
      ),
    );
    expect(find.text('오늘 마감'), findsOneWidget);
    expect(find.textContaining('준비 중'), findsNothing);
    expect(find.text('주문 멈춤'), findsNothing);
    expect(find.text('주문 받는 중'), findsNothing);
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('미공개이면 정지보다 준비 중을 우선하고 시작 시각을 표시한다', (tester) async {
    await tester.pumpWidget(
      buildCard(
        status: BoothOrderStatus.paused,
        isPublished: false,
        startsAt: DateTime(2026, 11, 29, 10, 5),
      ),
    );
    expect(find.text('준비 중 · 10:05부터'), findsOneWidget);
    expect(find.text('주문 멈춤'), findsNothing);
    expect(find.byType(TextButton), findsNothing);
    expect(
      tester.widgetList<Container>(find.byType(Container)).any((container) {
        final decoration = container.decoration;
        return decoration is BoxDecoration &&
            decoration.shape == BoxShape.circle &&
            decoration.color == AppColors.muted;
      }),
      isTrue,
    );
  });

  testWidgets('운영 시간 밖이면 정지보다 준비 중을 우선한다', (tester) async {
    await tester.pumpWidget(
      buildCard(
        status: BoothOrderStatus.paused,
        isWithinOperatingHours: false,
        startsAt: DateTime(2026, 11, 29, 10),
      ),
    );
    expect(find.text('준비 중 · 10:00부터'), findsOneWidget);
    expect(find.text('다시 받기'), findsNothing);
  });

  testWidgets('상위 조건이 없으면 주문 정지와 다시 받기를 표시한다', (tester) async {
    await tester.pumpWidget(buildCard(status: BoothOrderStatus.paused));
    expect(find.text('주문 멈춤'), findsOneWidget);
    expect(find.text('다시 받기'), findsOneWidget);
    expect(find.text('주문 받는 중'), findsNothing);
  });

  testWidgets('접수 상태이면 주문 받는 중과 긴급 정지를 표시한다', (tester) async {
    await tester.pumpWidget(buildCard(status: BoothOrderStatus.accepting));
    expect(find.text('주문 받는 중'), findsOneWidget);
    expect(find.text('긴급 정지'), findsOneWidget);
    expect(find.text('오늘 마감'), findsNothing);
  });

  testWidgets('시작 시각이 없으면 임의 시각을 표시하지 않는다', (tester) async {
    await tester.pumpWidget(buildCard(status: BoothOrderStatus.preparing));
    expect(find.text('준비 중'), findsOneWidget);
    expect(find.textContaining('부터'), findsNothing);
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('서버 상태 갱신 시 카드의 표시 상태도 갱신된다', (tester) async {
    await tester.pumpWidget(buildCard(status: BoothOrderStatus.closed));
    expect(find.text('오늘 마감'), findsOneWidget);
    await tester.pumpWidget(buildCard(status: BoothOrderStatus.accepting));
    expect(find.text('오늘 마감'), findsNothing);
    expect(find.text('주문 받는 중'), findsOneWidget);
  });

  testWidgets('확인 창이 열린 사이 마감되면 상태 변경 요청을 보내지 않는다', (tester) async {
    final closed = ValueNotifier(false);
    addTearDown(closed.dispose);
    var requests = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: closed,
            builder: (context, isClosed, child) => BoothOrderStatusCard(
              status: BoothOrderStatus.accepting,
              paymentCount: 0,
              totalCredits: 0,
              isClosed: isClosed,
              onStatusChanged: (_) async {
                requests++;
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('긴급 정지'));
    // 확인 창 뒤에는 진행 표시가 계속 회전하므로 전체 애니메이션 종료를 기다리지 않습니다.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    closed.value = true;
    await tester.pump();
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(requests, 0);
    expect(find.text('오늘 마감'), findsOneWidget);
  });
}
