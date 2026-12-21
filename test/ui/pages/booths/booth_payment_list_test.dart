import 'package:bazaar_app/core/theme/app_colors.dart';
import 'package:bazaar_app/data/models/booth_payment.dart';
import 'package:bazaar_app/ui/components/credit_amount/credit_amount.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_payment_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../tool/preview_booth.dart' as preview;

final date = DateTime.utc(2026, 12, 18, 3, 41);
BoothPayment payment(int no, {DateTime? at, String masked = '이*원'}) =>
    BoothPayment(
      id: no,
      no: no,
      paidAt: at ?? date.subtract(Duration(minutes: 31 - no)),
      buyerMasked: masked,
      total: 7000,
      itemsSummary: '치즈 타코야끼 6알 × 2',
      items: const [BoothPaymentItem(name: '치즈 타코야끼 6알', quantity: 2)],
    );

Widget screen(
  List<BoothPayment> payments, {
  double scale = 1,
  bool hasMore = false,
  int? totalCount,
  String? error,
  VoidCallback? loadMore,
}) => MaterialApp(
  home: Scaffold(
    body: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: BoothPaymentList(
        payments: payments,
        date: date,
        hasMore: hasMore,
        totalCount: totalCount,
        nextPageError: error,
        onLoadMore: loadMore,
      ),
    ),
  ),
);

void main() {
  testWidgets('서울 오늘의 완료 API 목록을 번호순으로 표시하고 원본을 바꾸지 않는다', (tester) async {
    final source = [
      payment(29),
      payment(31),
      payment(30),
      payment(34, at: DateTime.utc(2026, 12, 17, 14, 59)),
    ];
    await tester.pumpWidget(screen(source));
    expect(find.text('오늘 결제 3건'), findsOneWidget);
    expect(find.text('34'), findsNothing);
    expect(
      tester.getTopLeft(find.text('31')).dy,
      lessThan(tester.getTopLeft(find.text('30')).dy),
    );
    expect(
      tester.getTopLeft(find.text('30')).dy,
      lessThan(tester.getTopLeft(find.text('29')).dy),
    );
    expect(source.map((item) => item.no), [29, 31, 30, 34]);
  });

  testWidgets('시각이 역전돼도 31번이 30번보다 위에 있고 방금 강조도 31번에 남는다', (tester) async {
    final source = [
      payment(30, at: DateTime.utc(2026, 12, 18, 1, 1)),
      payment(31, at: DateTime.utc(2026, 12, 18, 1)),
    ];
    await tester.pumpWidget(screen(source));
    expect(
      tester.getTopLeft(find.text('31')).dy,
      lessThan(tester.getTopLeft(find.text('30')).dy),
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('booth-payment-31')),
        matching: find.text('방금'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('booth-payment-30')),
        matching: find.text('방금'),
      ),
      findsNothing,
    );
    expect(source.first.no, 30);
  });

  testWidgets('서버 이름 마스킹과 메뉴 요약을 그대로 표시하고 금액 코인을 쓴다', (tester) async {
    await tester.pumpWidget(screen([payment(31, masked: '남**수')]));
    expect(find.text('치즈 타코야끼 6알 × 2'), findsOneWidget);
    expect(find.text('12:41 · 남**수'), findsOneWidget);
    final amount = tester.widget<AppCreditAmount>(find.byType(AppCreditAmount));
    expect(amount.amount, 7000);
    expect(amount.showCoin, isTrue);
    expect(amount.fontSize, 16);
  });

  testWidgets('52 정사각·반경14와 번호 기반 최신 강조를 유지한다', (tester) async {
    await tester.pumpWidget(screen([payment(30), payment(31)]));
    final latest = find.byKey(const ValueKey('booth-payment-number-31'));
    expect(tester.getSize(latest), const Size(52, 52));
    final decoration =
        tester.widget<Container>(latest).decoration! as BoxDecoration;
    expect(decoration.color, AppColors.primary);
    expect(decoration.borderRadius, BorderRadius.circular(14));
    final previous =
        tester
                .widget<Container>(
                  find.byKey(const ValueKey('booth-payment-number-30')),
                )
                .decoration!
            as BoxDecoration;
    expect(previous.color, AppColors.weakBackground);
  });

  testWidgets('빈 목록에는 최신 배지가 없다', (tester) async {
    await tester.pumpWidget(screen([]));
    expect(find.text('오늘 결제 0건'), findsOneWidget);
    expect(find.text('아직 완료된 결제가 없어요'), findsOneWidget);
    expect(find.text('방금'), findsNothing);
  });

  testWidgets('서울 자정 경계로 오늘 결제를 선택한다', (tester) async {
    await tester.pumpWidget(
      screen([
        payment(30, at: DateTime.utc(2026, 12, 17, 14, 59)),
        payment(31, at: DateTime.utc(2026, 12, 17, 15)),
      ]),
    );
    expect(find.text('오늘 결제 1건'), findsOneWidget);
    expect(find.text('00:00 · 이*원'), findsOneWidget);
  });

  testWidgets('부분 목록의 길이 대신 서버 총건수를 표시하고 다음 페이지 오류를 안내한다', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      screen(
        [payment(31)],
        hasMore: true,
        totalCount: 3,
        error: '다음 결제를 불러오지 못했어요',
        loadMore: () => retries++,
      ),
    );
    expect(find.text('오늘 결제 3건'), findsOneWidget);
    await tester.tap(find.text('다시 시도'));
    expect(retries, 1);
    await tester.pumpWidget(screen([payment(31)], hasMore: true));
    expect(find.text('오늘 결제'), findsOneWidget);
    expect(find.text('오늘 결제 1건'), findsNothing);
  });

  testWidgets('좁은 화면·큰 글자에서도 넘치지 않는다', (tester) async {
    tester.view.physicalSize = const Size(320, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(screen([payment(31)], scale: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('360 화면에서 헤더 문구는 좌우 한 줄로 표시한다', (tester) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(screen([payment(31)]));
    final left = tester.getRect(find.text('오늘 결제 1건'));
    final right = tester.getRect(find.text('새 결제가 위에 쌓여요'));
    expect(left.center.dy, closeTo(right.center.dy, 1));
    expect(left.left, 16);
    expect(right.right, 344);
  });

  testWidgets('안내 문구를 고정한 채 마지막 결제까지 스크롤한다', (tester) async {
    await tester.pumpWidget(
      screen([for (var no = 1; no <= 31; no++) payment(no)]),
    );
    final header = tester.getTopLeft(find.text('오늘 결제 31건'));
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('booth-payment-1')),
      400,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('오늘 결제 31건')), header);
    final last = tester.getRect(find.byKey(const ValueKey('booth-payment-1')));
    final viewport = tester.getRect(find.byType(ListView));
    expect(last.top, greaterThanOrEqualTo(viewport.top));
    expect(last.bottom, lessThanOrEqualTo(viewport.bottom + 1));
  });

  testWidgets('운영 미리보기에서도 상태 카드와 탭이 고정된다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: preview.BoothPreviewPage()),
    );
    final top = tester.getTopLeft(find.text('주문 받는 중'));
    final tab = tester.getTopLeft(find.text('결제 번호'));
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('주문 받는 중')), top);
    expect(tester.getTopLeft(find.text('결제 번호')), tab);
    expect(tester.takeException(), isNull);
  });
}
