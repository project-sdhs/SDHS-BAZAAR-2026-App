import 'package:bazaar_app/core/theme/app_colors.dart';
import 'package:bazaar_app/ui/components/markdown/app_markdown.dart';
import 'package:bazaar_app/ui/pages/booth_detail/booth_sample.dart';
import 'package:bazaar_app/ui/pages/booth_detail/widgets/booth_intro_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _coinKey = Key('coin');

Future<void> _pump(WidgetTester tester, String markdown) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: BoothIntroCard(
          markdown: markdown,
          coin: const SizedBox(key: _coinKey),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('샘플 소개 글: 굵은 제목 · 본문 · · 안내 목록 · 금액 코인', (tester) async {
    await _pump(tester, sampleBooth.description!);

    expect(find.text('즉석에서 굽는 타코야끼'), findsOneWidget);
    expect(find.textContaining('2학년 3반이 직접 준비했습니다.'), findsOneWidget);
    expect(find.text('· '), findsNWidgets(2));
    expect(find.byKey(_coinKey), findsOneWidget);
    expect(find.bySemanticsLabel('포장 용기는 개당 200 크레딧가 추가됩니다'), findsOneWidget);

    // Text.rich 는 바깥에 기본 글자 모양을 한 겹 씌우므로, 바깥부터 물려받은 모양을 봅니다.
    TextStyle? style;
    void visit(InlineSpan span, TextStyle? inherited) {
      final merged = inherited?.merge(span.style) ?? span.style;
      if (span is! TextSpan) return;
      if (span.text == '즉석에서 굽는 타코야끼') style ??= merged;
      for (final child in span.children ?? const <InlineSpan>[]) {
        visit(child, merged);
      }
    }

    for (final rich in tester.widgetList<RichText>(
      find.descendant(
        of: find.byType(AppMarkdown),
        matching: find.byType(RichText),
      ),
    )) {
      visit(rich.text, null);
    }
    expect(style?.fontWeight, FontWeight.w700);
    expect(style?.color, AppColors.foreground);
  });

  testWidgets('회색 면 · 16 둥근 모서리 · 16 안쪽 여백의 카드', (tester) async {
    await _pump(tester, '본문');

    final box = tester.widget<Container>(
      find.descendant(
        of: find.byType(BoothIntroCard),
        matching: find.byType(Container),
      ),
    );
    final decoration = box.decoration! as BoxDecoration;
    expect(decoration.color, AppColors.surface);
    expect(decoration.borderRadius, BorderRadius.circular(16));
    expect(box.padding, const EdgeInsets.all(16));
  });
}
