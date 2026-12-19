import 'package:bazaar_app/core/theme/app_colors.dart';
import 'package:bazaar_app/data/models/credit_transaction.dart';
import 'package:bazaar_app/data/models/payment.dart';
import 'package:bazaar_app/ui/components/credit_amount/credit_amount.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_payment_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../tool/preview_booth.dart' as preview;

final date = DateTime.utc(2026, 12, 18, 3, 41);
BoothPaymentListItem payment(
  int no, {
  TransactionStatus status = TransactionStatus.completed,
  DateTime? at,
  String name = '이재원',
}) => BoothPaymentListItem(
  id: no,
  no: no,
  status: status,
  paidAt: at ?? date.subtract(Duration(minutes: 31 - no)),
  payerName: name,
  total: 7000,
  items: const [
    PaymentLine(
      menuId: 1,
      name: '치즈 타코야끼 6알',
      unitPrice: 3500,
      quantity: 2,
      amount: 7000,
    ),
  ],
);

Widget screen(List<BoothPaymentListItem> payments, {double scale = 1}) =>
    MaterialApp(
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: BoothPaymentList(payments: payments, date: date),
        ),
      ),
    );

void main() {
  test('한 글자·두 글자·긴 이름도 가린다', () {
    expect(maskBoothPayerName('이재원'), '이*원');
    expect(maskBoothPayerName('김민'), '김*');
    expect(maskBoothPayerName('남궁민수'), '남**수');
    expect(maskBoothPayerName('이'), '*');
    expect(maskBoothPayerName(''), '이름 없음');
    expect(maskBoothPayerName(' 김*연 '), '김*연');
  });

  testWidgets('서울 오늘의 차감 완료만 최신순으로 표시하고 확정 번호를 유지한다', (tester) async {
    final source = [
      payment(29),
      payment(31),
      payment(30),
      payment(32, status: TransactionStatus.pending),
      payment(33, status: TransactionStatus.refunded),
      payment(34, at: DateTime.utc(2026, 12, 17, 14, 59)),
    ];
    await tester.pumpWidget(screen(source));
    expect(find.text('오늘 결제 3건'), findsOneWidget);
    for (final hidden in [32, 33, 34]) {
      expect(find.text('$hidden'), findsNothing);
    }
    expect(
      tester.getTopLeft(find.text('31')).dy,
      lessThan(tester.getTopLeft(find.text('30')).dy),
    );
    expect(
      tester.getTopLeft(find.text('30')).dy,
      lessThan(tester.getTopLeft(find.text('29')).dy),
    );
    expect(source.map((item) => item.no), [29, 31, 30, 32, 33, 34]);
    expect(find.text('방금'), findsOneWidget);
  });

  testWidgets('메뉴 × 수량·서울 시각·마스킹·금액 코인을 표시한다', (tester) async {
    await tester.pumpWidget(screen([payment(31)]));
    expect(find.text('치즈 타코야끼 6알 × 2'), findsOneWidget);
    expect(find.text('12:41 · 이*원'), findsOneWidget);
    expect(find.textContaining('이재원'), findsNothing);
    final amount = tester.widget<AppCreditAmount>(find.byType(AppCreditAmount));
    expect(amount.amount, 7000);
    expect(amount.showCoin, isTrue);
    expect(amount.fontSize, 16);
  });

  testWidgets('52 정사각·반경14와 최신 결제 강조가 새 데이터에 맞춰 이동한다', (tester) async {
    await tester.pumpWidget(screen([payment(30)]));
    final number = find.byKey(const ValueKey('booth-payment-number-30'));
    expect(tester.getSize(number), const Size(52, 52));
    BoxDecoration decoration(Finder finder) =>
        tester.widget<Container>(finder).decoration! as BoxDecoration;
    expect(decoration(number).color, AppColors.primary);
    expect(decoration(number).borderRadius, BorderRadius.circular(14));
    await tester.pumpWidget(screen([payment(30), payment(31)]));
    expect(decoration(number).color, AppColors.weakBackground);
    expect(
      decoration(find.byKey(const ValueKey('booth-payment-number-31'))).color,
      AppColors.primary,
    );
    expect(find.text('방금'), findsOneWidget);
  });

  testWidgets('빈 목록에는 최근 결제 표시가 없다', (tester) async {
    await tester.pumpWidget(screen([]));
    expect(find.text('오늘 결제 0건'), findsOneWidget);
    expect(find.text('아직 완료된 결제가 없어요'), findsOneWidget);
    expect(find.text('방금'), findsNothing);
  });

  testWidgets('서울 자정 경계에서 오늘 결제를 선택한다', (tester) async {
    await tester.pumpWidget(
      screen([
        payment(30, at: DateTime.utc(2026, 12, 17, 14, 59)),
        payment(31, at: DateTime.utc(2026, 12, 17, 15)),
      ]),
    );
    expect(find.text('오늘 결제 1건'), findsOneWidget);
    expect(find.text('00:00 · 이*원'), findsOneWidget);
  });

  testWidgets('좁은 화면·큰 글자·긴 메뉴와 이름에서도 넘치지 않는다', (tester) async {
    tester.view.physicalSize = const Size(320, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      screen([payment(31, name: '아주긴이름을가진손님')], scale: 2),
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('360 화면에서 두 안내 문구가 좌우 한 줄에 배치된다', (tester) async {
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
    expect(tester.takeException(), isNull);
  });

  testWidgets('안내 문구는 고정되고 결제 번호 목록만 세로로 스크롤된다', (tester) async {
    await tester.pumpWidget(
      screen([for (var no = 1; no <= 31; no++) payment(no)]),
    );
    final header = tester.getTopLeft(find.text('오늘 결제 31건'));
    final first = tester.getTopLeft(
      find.byKey(const ValueKey('booth-payment-31')),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('오늘 결제 31건')), header);
    final topRow = find.byKey(const ValueKey('booth-payment-31'));
    expect(
      topRow.evaluate().isEmpty || tester.getTopLeft(topRow).dy < first.dy,
      isTrue,
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('booth-payment-1')),
      400,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();
    final last = tester.getRect(find.byKey(const ValueKey('booth-payment-1')));
    final viewport = tester.getRect(find.byType(ListView));
    expect(last.top, greaterThanOrEqualTo(viewport.top));
    expect(last.bottom, lessThanOrEqualTo(viewport.bottom + 1));
    expect(tester.takeException(), isNull);
  });
  testWidgets('운영 미리보기에서 목록을 움직여도 상태 카드와 탭은 고정된다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: preview.BoothPreviewPage()),
    );
    final status = tester.getTopLeft(find.text('주문 받는 중'));
    final tabs = tester.getTopLeft(find.text('결제 번호'));
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scrollable.position.maxScrollExtent, greaterThan(0));
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(scrollable.position.pixels, greaterThan(0));
    expect(tester.getTopLeft(find.text('주문 받는 중')), status);
    expect(tester.getTopLeft(find.text('결제 번호')), tabs);
    expect(tester.takeException(), isNull);
  });
}
