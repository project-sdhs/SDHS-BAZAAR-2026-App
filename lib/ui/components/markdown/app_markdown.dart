import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../credit_amount/credit_amounts.dart';

/// 마크다운 한 덩어리 (제목 · 문단 · 목록 한 줄).
enum MarkdownBlockType { heading, paragraph, listItem }

class MarkdownBlock {
  const MarkdownBlock(this.type, this.text, {this.marker = '·'});

  final MarkdownBlockType type;

  /// 줄 앞 기호(`#`, `-`, `1.`)를 뺀 글자. 굵게 등 줄 안 문법은 그대로 남아 있습니다.
  final String text;

  /// 목록 앞에 붙일 글자. 순서 없는 목록은 `·`, 번호 목록은 `1.` 처럼 원래 번호.
  final String marker;

  @override
  bool operator ==(Object other) =>
      other is MarkdownBlock &&
      other.type == type &&
      other.text == text &&
      other.marker == marker;

  @override
  int get hashCode => Object.hash(type, text, marker);

  @override
  String toString() => 'MarkdownBlock($type, "$text", $marker)';
}

/// 부스 소개처럼 짧은 글에 쓰는 마크다운 보기.
///
/// 지원하는 문법 (나머지는 글자 그대로 보여 줍니다):
/// - 제목 `#` ~ `######` → 굵은 제목 한 줄
/// - 목록 `-` · `*` · `+` · `·` → `·` 목록, `1.` → 번호 목록
/// - 빈 줄로 문단을 나누고, 문단 안 줄바꿈은 그대로 줄바꿈
/// - 줄 안: `**굵게**` · `__굵게__`, `*기울임*`, `` `코드` `` (글자만), `[글자](주소)` (글자만), `\*` 같은 이스케이프
/// - 금액 `200C` · `200크레딧` → 숫자 + 코인 ([AppCreditText] 와 같은 규칙)
///
/// HTML · 이미지 · 표는 그리지 않습니다.
class AppMarkdown extends StatelessWidget {
  const AppMarkdown(
    this.data, {
    super.key,
    this.style,
    this.headingStyle,
    this.blockGap = AppSpacing.s8,
    this.coin,
  });

  final String data;

  /// 본문 · 목록 글자
  final TextStyle? style;

  /// 제목 글자. 없으면 본문 글자를 굵게.
  final TextStyle? headingStyle;

  /// 제목 · 문단 · 목록 묶음 사이 간격. 목록 줄끼리는 붙입니다.
  final double blockGap;

  /// 테스트 등에서 코인 이미지를 바꿀 때 씁니다.
  final Widget? coin;

  static final RegExp _heading = RegExp(r'^\s{0,3}#{1,6}\s+(.*?)\s*#*\s*$');
  static final RegExp _bullet = RegExp(r'^\s*[-*+·•]\s+(.*)$');
  static final RegExp _ordered = RegExp(r'^\s*(\d{1,3})[.)]\s+(.*)$');

  /// [data] 를 덩어리로 나눕니다. 빈 줄은 문단을 끊기만 하고 덩어리가 되지 않습니다.
  static List<MarkdownBlock> parse(String data) {
    final blocks = <MarkdownBlock>[];
    final paragraph = <String>[];

    void flush() {
      if (paragraph.isEmpty) return;
      blocks.add(
        MarkdownBlock(MarkdownBlockType.paragraph, paragraph.join('\n')),
      );
      paragraph.clear();
    }

    for (final raw in data.replaceAll('\r\n', '\n').split('\n')) {
      final line = raw.trimRight();
      if (line.trim().isEmpty) {
        flush();
        continue;
      }
      final heading = _heading.firstMatch(line);
      if (heading != null) {
        flush();
        blocks.add(MarkdownBlock(MarkdownBlockType.heading, heading[1]!));
        continue;
      }
      final bullet = _bullet.firstMatch(line);
      if (bullet != null) {
        flush();
        blocks.add(
          MarkdownBlock(MarkdownBlockType.listItem, bullet[1]!.trim()),
        );
        continue;
      }
      final ordered = _ordered.firstMatch(line);
      if (ordered != null) {
        flush();
        blocks.add(
          MarkdownBlock(
            MarkdownBlockType.listItem,
            ordered[2]!.trim(),
            marker: '${ordered[1]}.',
          ),
        );
        continue;
      }
      paragraph.add(line.trim());
    }
    flush();
    return blocks;
  }

  /// 줄 안 문법. 순서대로: 이스케이프, 코드, 링크, 굵게, 기울임.
  static final RegExp _inline = RegExp(
    r'\\([\\`*_\[\]()#+\-.!])'
    r'|`([^`]+)`'
    r'|\[([^\]]+)\]\([^)]*\)'
    r'|\*\*(.+?)\*\*'
    r'|__(.+?)__'
    r'|\*(?!\s)(.+?)(?<!\s)\*',
  );

  /// 줄 안 문법을 풀어 (글자, 굵게, 기울임) 조각으로 나눕니다. 화면 낭독용 글자를 만들 때도 씁니다.
  static List<({String text, bool bold, bool italic})> inline(
    String text, {
    bool bold = false,
    bool italic = false,
  }) {
    final runs = <({String text, bool bold, bool italic})>[];
    void add(String value, {bool? b, bool? i}) {
      if (value.isEmpty) return;
      runs.add((text: value, bold: b ?? bold, italic: i ?? italic));
    }

    var start = 0;
    for (final m in _inline.allMatches(text)) {
      add(text.substring(start, m.start));
      if (m[1] != null) {
        add(m[1]!);
      } else if (m[2] != null) {
        add(m[2]!);
      } else if (m[3] != null) {
        runs.addAll(inline(m[3]!, bold: bold, italic: italic));
      } else if (m[4] != null || m[5] != null) {
        runs.addAll(inline(m[4] ?? m[5]!, bold: true, italic: italic));
      } else if (m[6] != null) {
        runs.addAll(inline(m[6]!, bold: bold, italic: true));
      }
      start = m.end;
    }
    add(text.substring(start));
    return runs;
  }

  /// 문법 기호를 뺀 글자 (화면 낭독 · 검색용).
  static String plainText(String text) =>
      [for (final run in inline(text)) run.text].join();

  Widget _rich(BuildContext context, String text, TextStyle base) {
    final fontSize = base.fontSize ?? 14;
    // 조각을 한 문장으로 합쳐 금액을 찾아야 `**3,000**C` 처럼 강조 경계에 걸친 금액도 코인이 됩니다.
    final spans = AppCreditText.styledSpans(
      [
        for (final run in inline(text))
          (
            text: run.text,
            style: TextStyle(
              fontWeight: run.bold ? FontWeight.w700 : null,
              fontStyle: run.italic ? FontStyle.italic : null,
            ),
          ),
      ],
      fontSize: fontSize,
      coin: coin,
    );
    return Semantics(
      label: AppCreditText.semanticsLabel(plainText(text)),
      excludeSemantics: true,
      child: Text.rich(TextSpan(style: base, children: spans)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final heading = headingStyle ?? base.copyWith(fontWeight: FontWeight.w700);
    final blocks = parse(data);

    final children = <Widget>[];
    MarkdownBlock? previous;
    for (final block in blocks) {
      final joinsList =
          previous?.type == MarkdownBlockType.listItem &&
          block.type == MarkdownBlockType.listItem;
      if (previous != null && !joinsList) {
        children.add(SizedBox(height: blockGap));
      }
      children.add(switch (block.type) {
        MarkdownBlockType.heading => _rich(context, block.text, heading),
        MarkdownBlockType.paragraph => _rich(context, block.text, base),
        MarkdownBlockType.listItem => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(child: Text('${block.marker} ', style: base)),
            Expanded(child: _rich(context, block.text, base)),
          ],
        ),
      });
      previous = block;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }
}
