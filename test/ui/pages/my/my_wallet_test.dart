import 'package:flutter/material.dart';
import 'package:bazaar_app/core/theme/app_colors.dart';
import 'package:bazaar_app/ui/components/buttons/buttons.dart';
import 'package:bazaar_app/ui/pages/credit/credit_page.dart';

import 'dart:async';

import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/models/credit_summary.dart';
import 'package:bazaar_app/ui/components/credit_amount/credit_amounts.dart';
import 'package:bazaar_app/ui/pages/my/widgets/my_wallet.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_payment_repository.dart';
import '../../../support/payment_app.dart';
import '../../../support/payment_fixtures.dart';

void main() {
  testWidgets('wallet shows shared balance and caption used amount', (
    tester,
  ) async {
    final store = await pumpPaymentApp(tester, initialLocation: Routes.my);
    final qr = tester.widget<AppButton>(
      find.byWidgetPredicate(
        (widget) => widget is AppButton && widget.label == 'QR 결제',
      ),
    );
    expect(qr.variant.background, AppColors.canvas);
    expect(qr.variant.foreground, AppColors.foreground);
    final title = tester.widget<Text>(find.text('보유 크레딧'));
    expect(title.style!.fontSize, 15);
    expect(title.style!.fontWeight, FontWeight.w500);
    expect(title.style!.color, AppColors.body);
    final card = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(MyWallet),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(card.padding, const EdgeInsets.all(20));
    final amounts = tester
        .widgetList<AppCreditAmount>(
          find.descendant(
            of: find.byType(MyWallet),
            matching: find.byType(AppCreditAmount),
          ),
        )
        .toList();
    expect(amounts.first.amount, store.balance);
    expect(amounts.first.type, CreditAmountType.tile);
    expect(amounts.last.amount, store.used);
    expect(amounts.last.type, CreditAmountType.caption);
    expect(amounts.last.fontSize, isNull);
    expect(tester.takeException(), isNull);

    await tester.tap(
      find.byWidgetPredicate((w) => w is AppButton && w.label == '충전하기'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MyWallet), findsNothing);
    expect(find.byType(CreditPage), findsOneWidget);
  });

  testWidgets('QR button changes to pay tab', (tester) async {
    await pumpPaymentApp(tester, initialLocation: Routes.my);
    await tester.tap(
      find.descendant(
        of: find.byType(MyWallet),
        matching: find.byWidgetPredicate(
          (w) => w is AppButton && w.label == 'QR 결제',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MyWallet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'failed credit does not show zero usage and retry restores wallet',
    (tester) async {
      var fail = true;
      final store = await pumpPaymentApp(
        tester,
        initialLocation: Routes.my,
        repository: FakePaymentRepository(
          credit: () async {
            if (fail) throw const ApiNetworkException();
            return fixtureCredit();
          },
        ),
      );
      expect(find.text('잔액을 불러오지 못했어요'), findsOneWidget);
      expect(find.text('사용액을 불러오지 못했어요'), findsOneWidget);
      fail = false;
      await tester.tap(find.byTooltip('잔액 다시 불러오기'));
      await tester.pumpAndSettle();
      expect(store.hasBalance, isTrue);
      expect(find.text('사용액을 불러오지 못했어요'), findsNothing);
    },
  );

  testWidgets('loading credit keeps a placeholder until response arrives', (
    tester,
  ) async {
    final credit = Completer<CreditSummary>();
    await pumpPaymentApp(
      tester,
      initialLocation: Routes.my,
      repository: FakePaymentRepository(credit: () => credit.future),
      settle: false,
    );
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(MyWallet),
        matching: find.byType(AppCreditAmount),
      ),
      findsNothing,
    );
    credit.complete(fixtureCredit());
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(MyWallet),
        matching: find.byType(AppCreditAmount),
      ),
      findsNWidgets(2),
    );
  });
}
