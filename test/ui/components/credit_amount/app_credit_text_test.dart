import 'package:bazaar_app/data/models/booth_detail.dart';
import 'package:bazaar_app/ui/components/credit_amount/credit_amounts.dart';
import 'package:bazaar_app/ui/pages/booth_detail/widgets/booth_intro_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _coinKey = Key('coin');

Widget _wrap(Widget child, {double width = 390}) => MaterialApp(
  home: Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(width: width, child: child),
    ),
  ),
);

String _plain(WidgetTester tester) {
  final rich = tester.widget<RichText>(find.byType(RichText).first);
  return rich.text.toPlainText(includePlaceholders: false);
}

void main() {
  test('문장 속 금액만 크레딧으로 읽음', () {
    expect(
      AppCreditText.semanticsLabel('포장 용기는 개당 200크레딧이 추가됩니다'),
      '포장 용기는 개당 200 크레딧이 추가됩니다',
    );
    expect(
      AppCreditText.semanticsLabel('세트는 3000C, 단품은 1,500 크레딧'),
      '세트는 3,000 크레딧, 단품은 1,500 크레딧',
    );
    expect(
      AppCreditText.semanticsLabel('점심시간(12:00–13:00) · 2학년 3반 · 10CM'),
      '점심시간(12:00–13:00) · 2학년 3반 · 10CM',
    );
  });

  testWidgets('금액을 쉼표 숫자 + 코인 이미지로 바꿈', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AppCreditText(
          '세트는 3000C, 포장은 200크레딧이에요',
          coin: SizedBox(key: _coinKey),
        ),
      ),
    );

    expect(_plain(tester), '세트는 3,000, 포장은 200이에요');
    expect(find.byKey(_coinKey), findsNWidgets(2));
    expect(
      find.bySemanticsLabel('세트는 3,000 크레딧, 포장은 200 크레딧이에요'),
      findsOneWidget,
    );
  });

  testWidgets('금액이 없으면 코인 없이 그대로', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AppCreditText('점심시간은 대기가 길 수 있어요', coin: SizedBox(key: _coinKey)),
      ),
    );

    expect(_plain(tester), '점심시간은 대기가 길 수 있어요');
    expect(find.byKey(_coinKey), findsNothing);
  });

  testWidgets('좁은 폭에서도 한 문장으로 줄바꿈', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AppCreditText(
          '포장 용기는 개당 200크레딧이 추가되고 소스를 추가하면 300크레딧이 더 붙어요',
          style: TextStyle(fontSize: 15, height: 24 / 15),
          coin: SizedBox(key: _coinKey),
        ),
        width: 160,
      ),
    );

    expect(find.byType(RichText), findsOneWidget);
    expect(tester.getSize(find.byType(AppCreditText)).height, greaterThan(24));
    expect(tester.takeException(), isNull);
  });

  testWidgets('부스 소개 카드의 본문 · 안내 금액에 코인 표시', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const BoothIntroCard(
          intro: BoothIntro(
            title: '즉석 타코야끼',
            body: '8알 세트는 3000C예요',
            notes: ['포장 용기는 개당 200크레딧이 추가됩니다'],
          ),
        ),
      ),
    );

    expect(find.byType(AppCreditText), findsNWidgets(2));
    expect(find.bySemanticsLabel('8알 세트는 3,000 크레딧예요'), findsOneWidget);
    expect(find.bySemanticsLabel('포장 용기는 개당 200 크레딧이 추가됩니다'), findsOneWidget);
    expect(find.byType(Image), findsNWidgets(2));
  });
}
