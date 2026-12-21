import 'package:bazaar_app/ui/components/markdown/app_markdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _coinKey = Key('coin');

Widget _wrap(Widget child, {double width = 320}) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(width: width, child: child),
    ),
  ),
);

/// 화면에 그려진 글자 (코인 자리는 빈칸 문자).
List<String> _texts(WidgetTester tester) => [
  for (final rich in tester.widgetList<RichText>(find.byType(RichText)))
    rich.text.toPlainText(includePlaceholders: false),
];

/// [text] 조각이 실제로 그려지는 글자 모양 (바깥 조각 모양을 차례로 물려받은 결과).
TextStyle? _styleOf(WidgetTester tester, String text) {
  TextStyle? found;
  void visit(InlineSpan span, TextStyle? inherited) {
    final style = inherited?.merge(span.style) ?? span.style;
    if (span is TextSpan) {
      if (span.text == text) found ??= style;
      for (final child in span.children ?? const <InlineSpan>[]) {
        visit(child, style);
      }
    }
  }

  for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
    visit(rich.text, null);
  }
  return found;
}

void main() {
  group('parse', () {
    test('제목 · 문단 · 목록으로 나누고 빈 줄은 문단만 끊는다', () {
      expect(
        AppMarkdown.parse('''
### 즉석에서 굽는 타코야끼

첫 줄
둘째 줄

- 점심시간은 붐벼요
* 포장 가능
1. 주문
2) 결제
'''),
        const [
          MarkdownBlock(MarkdownBlockType.heading, '즉석에서 굽는 타코야끼'),
          MarkdownBlock(MarkdownBlockType.paragraph, '첫 줄\n둘째 줄'),
          MarkdownBlock(MarkdownBlockType.listItem, '점심시간은 붐벼요'),
          MarkdownBlock(MarkdownBlockType.listItem, '포장 가능'),
          MarkdownBlock(MarkdownBlockType.listItem, '주문', marker: '1.'),
          MarkdownBlock(MarkdownBlockType.listItem, '결제', marker: '2.'),
        ],
      );
    });

    test('윈도우 줄바꿈 · 닫는 # · 앞뒤 공백을 정리한다', () {
      expect(AppMarkdown.parse('# 제목 ##\r\n\r\n  본문  \r\n'), const [
        MarkdownBlock(MarkdownBlockType.heading, '제목'),
        MarkdownBlock(MarkdownBlockType.paragraph, '본문'),
      ]);
    });

    test('기호 뒤에 띄어쓰기가 없으면 목록 · 제목이 아니다', () {
      expect(AppMarkdown.parse('#해시태그\n**굵은** 문장\n-5도'), const [
        MarkdownBlock(MarkdownBlockType.paragraph, '#해시태그\n**굵은** 문장\n-5도'),
      ]);
    });

    test('빈 글은 아무것도 없다', () {
      expect(AppMarkdown.parse(''), isEmpty);
      expect(AppMarkdown.parse('\n  \n'), isEmpty);
    });
  });

  group('inline', () {
    test('굵게 · 기울임 · 코드 · 링크 · 이스케이프를 풀어낸다', () {
      expect(AppMarkdown.inline('가 **굵게** 나 *기울임* 다'), [
        (text: '가 ', bold: false, italic: false),
        (text: '굵게', bold: true, italic: false),
        (text: ' 나 ', bold: false, italic: false),
        (text: '기울임', bold: false, italic: true),
        (text: ' 다', bold: false, italic: false),
      ]);
      expect(
        AppMarkdown.plainText(r'`코드` [인스타](https://x.y) \*별\* __굵게__'),
        '코드 인스타 *별* 굵게',
      );
    });

    test('짝이 없거나 띄어 쓴 별표는 글자 그대로', () {
      expect(AppMarkdown.plainText('3 * 4 = 12, 별표*'), '3 * 4 = 12, 별표*');
    });
  });

  testWidgets('제목은 굵게, 목록은 · 를 붙여 그린다', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AppMarkdown(
          '### 소개\n\n본문 **강조**\n\n- 하나\n- 둘\n1. 첫째',
          style: TextStyle(fontSize: 15),
        ),
      ),
    );

    expect(_texts(tester), ['소개', '본문 강조', '· ', '하나', '· ', '둘', '1. ', '첫째']);

    expect(_styleOf(tester, '소개')?.fontWeight, FontWeight.w700);
    expect(_styleOf(tester, '강조')?.fontWeight, FontWeight.w700);
    expect(_styleOf(tester, '본문 ')?.fontWeight, isNot(FontWeight.w700));
  });

  testWidgets('목록 줄끼리는 붙이고, 다른 덩어리 사이는 간격을 둔다', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AppMarkdown(
          '문단\n\n- 하나\n- 둘',
          style: TextStyle(fontSize: 15, height: 1),
          blockGap: 10,
        ),
      ),
    );

    final paragraph = tester.getRect(find.text('문단'));
    final first = tester.getRect(find.text('하나'));
    final second = tester.getRect(find.text('둘'));
    expect(first.top - paragraph.bottom, 10);
    expect(second.top - first.bottom, 0);
  });

  testWidgets('본문 · 목록 속 금액을 코인으로 보여 주고 크레딧으로 읽는다', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AppMarkdown(
          '세트는 **3000C** 예요\n\n- 포장 용기는 개당 200크레딧',
          coin: SizedBox(key: _coinKey),
        ),
      ),
    );

    expect(find.byKey(_coinKey), findsNWidgets(2));
    expect(find.bySemanticsLabel('세트는 3,000 크레딧 예요'), findsOneWidget);
    expect(find.bySemanticsLabel('포장 용기는 개당 200 크레딧'), findsOneWidget);
    expect(_texts(tester), contains('세트는 3,000 예요'));
  });

  testWidgets('숫자에만 강조가 붙은 금액도 코인으로 보여 주고 화면과 같게 읽는다', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AppMarkdown(
          '가격 **3,000**C / *200*크레딧',
          coin: SizedBox(key: _coinKey),
        ),
      ),
    );

    expect(find.byKey(_coinKey), findsNWidgets(2));
    expect(_texts(tester), contains('가격 3,000 / 200'));
    expect(find.bySemanticsLabel('가격 3,000 크레딧 / 200 크레딧'), findsOneWidget);
    expect(_styleOf(tester, '3,000')?.fontWeight, FontWeight.w700);
    expect(_styleOf(tester, '200')?.fontStyle, FontStyle.italic);
  });

  testWidgets('단위에만 강조가 붙거나 숫자가 쪼개져도 금액 하나로 본다', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AppMarkdown(
          '세트 1,500**크레딧** · **1**,000C',
          coin: SizedBox(key: _coinKey),
        ),
      ),
    );

    expect(find.byKey(_coinKey), findsNWidgets(2));
    expect(_texts(tester), contains('세트 1,500 · 1,000'));
    expect(find.bySemanticsLabel('세트 1,500 크레딧 · 1,000 크레딧'), findsOneWidget);
  });

  testWidgets('금액 앞뒤 강조 글자는 모양을 유지한다', (tester) async {
    await tester.pumpWidget(
      _wrap(const AppMarkdown('**딱 3000C** 만', coin: SizedBox(key: _coinKey))),
    );

    expect(find.byKey(_coinKey), findsOneWidget);
    expect(_styleOf(tester, '딱 ')?.fontWeight, FontWeight.w700);
    expect(_styleOf(tester, '3,000')?.fontWeight, FontWeight.w700);
    expect(_styleOf(tester, ' 만')?.fontWeight, isNot(FontWeight.w700));
  });

  testWidgets('좁은 폭에서도 넘치지 않는다', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AppMarkdown(
          '### 아주 긴 부스 소개 제목이 여러 줄로 넘어가요\n\n'
          '- 점심시간(12:00–13:00)은 대기가 길 수 있고 포장 용기는 개당 200C가 추가됩니다',
          style: TextStyle(fontSize: 15, height: 24 / 15),
          coin: SizedBox(key: _coinKey),
        ),
        width: 120,
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
