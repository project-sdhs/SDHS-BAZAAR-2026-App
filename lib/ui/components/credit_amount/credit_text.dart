import 'package:flutter/material.dart';

import 'credit_amount.dart';

/// 문장 속 금액(`200크레딧`, `3000C`, `1,500 크레딧`)을 숫자 + 코인 이미지로 바꿔 보여 주는 텍스트.
///
/// 금액은 [AppCreditAmount.format] 으로 천 단위 쉼표를 붙이고, 코인은 글자와 같은 줄에
/// 들어가서 문장 줄바꿈이 그대로 유지됩니다. 금액 글자는 [style] 을 따릅니다.
class AppCreditText extends StatelessWidget {
  const AppCreditText(
    this.text, {
    super.key,
    this.style,
    this.coin,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;

  /// 테스트 등에서 코인 이미지를 바꿀 때 씁니다.
  final Widget? coin;
  final int? maxLines;
  final TextOverflow? overflow;

  /// 숫자(쉼표 허용) 뒤에 `크레딧` 또는 단독 `C` 가 붙은 금액.
  static final RegExp amountPattern = RegExp(
    r'(\d[\d,]*)\s*(크레딧|C(?![A-Za-z]))',
  );

  /// 화면 낭독기용 문장: 코인 대신 `N 크레딧` 으로 읽습니다.
  static String semanticsLabel(String text) => text.replaceAllMapped(
    amountPattern,
    (m) => '${AppCreditAmount.format(_parse(m[1]!))} 크레딧',
  );

  static int _parse(String digits) => int.parse(digits.replaceAll(',', ''));

  /// [text] 를 글자 조각과 코인 이미지 조각으로 나눕니다. 금액은 쉼표를 붙인 숫자 + 코인입니다.
  ///
  /// [style] 은 각 조각에 붙는 글자 모양(굵게 등), [fontSize] 는 코인 크기 기준입니다.
  static List<InlineSpan> spans(
    String text, {
    required double fontSize,
    TextStyle? style,
    Widget? coin,
  }) =>
      styledSpans([(text: text, style: style)], fontSize: fontSize, coin: coin);

  /// 글자 모양이 서로 다른 조각들을 한 문장으로 보고 금액을 찾습니다.
  ///
  /// 마크다운 `**3,000**C` 처럼 숫자와 단위가 다른 조각에 있어도 금액으로 인식하고,
  /// 숫자는 첫 숫자가 들어 있던 조각의 모양을 따릅니다. 금액이 아닌 글자는 원래 조각 모양을 유지합니다.
  static List<InlineSpan> styledSpans(
    List<({String text, TextStyle? style})> runs, {
    required double fontSize,
    Widget? coin,
  }) {
    final coinSize = fontSize * 0.82;
    final gap = fontSize * 0.14;

    final full = StringBuffer();
    final starts = <int>[];
    for (final run in runs) {
      starts.add(full.length);
      full.write(run.text);
    }
    final text = full.toString();

    TextStyle? styleAt(int offset) {
      for (var i = runs.length - 1; i >= 0; i--) {
        if (starts[i] <= offset && runs[i].text.isNotEmpty) {
          return runs[i].style;
        }
      }
      return runs.isEmpty ? null : runs.first.style;
    }

    final spans = <InlineSpan>[];

    /// [from, to) 구간의 글자를 원래 조각 모양대로 붙입니다.
    void addPlain(int from, int to) {
      for (var i = 0; i < runs.length; i++) {
        final s = starts[i];
        final e = s + runs[i].text.length;
        final a = from > s ? from : s;
        final b = to < e ? to : e;
        if (a < b) {
          spans.add(TextSpan(text: text.substring(a, b), style: runs[i].style));
        }
      }
    }

    var start = 0;
    for (final match in amountPattern.allMatches(text)) {
      addPlain(start, match.start);
      spans.add(
        TextSpan(
          text: AppCreditAmount.format(_parse(match[1]!)),
          style: styleAt(match.start),
        ),
      );
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: EdgeInsets.only(left: gap, right: gap * 0.5),
            child: SizedBox.square(
              dimension: coinSize,
              child: coin ?? Image.asset('assets/images/credit_coin.png'),
            ),
          ),
        ),
      );
      start = match.end;
    }
    addPlain(start, text.length);
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final effective = DefaultTextStyle.of(context).style.merge(style);
    final spans = AppCreditText.spans(
      text,
      fontSize: effective.fontSize ?? 14,
      coin: coin,
    );

    return Semantics(
      label: semanticsLabel(text),
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(style: style, children: spans),
        maxLines: maxLines,
        overflow: overflow,
      ),
    );
  }
}
