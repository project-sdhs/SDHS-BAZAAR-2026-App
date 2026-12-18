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
  /// 마크다운처럼 한 문단 안에서 글자 모양이 바뀌는 곳에서도 금액 표기를 맞추려고 따로 둡니다.
  static List<InlineSpan> spans(
    String text, {
    required double fontSize,
    TextStyle? style,
    Widget? coin,
  }) {
    final coinSize = fontSize * 0.82;
    final gap = fontSize * 0.14;

    final spans = <InlineSpan>[];
    var start = 0;
    for (final match in amountPattern.allMatches(text)) {
      if (match.start > start) {
        spans.add(
          TextSpan(text: text.substring(start, match.start), style: style),
        );
      }
      spans.add(
        TextSpan(text: AppCreditAmount.format(_parse(match[1]!)), style: style),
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
    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start), style: style));
    }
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
