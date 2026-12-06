import 'package:bazaar_app/ui/pages/booths/my/booth_operation_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('첫 프레임 너비가 0이어도 오류 없이 실제 크기로 갱신된다', (tester) async {
    Widget buildTabs(double width) => MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: BoothOperationTabs(selectedIndex: 0, onChanged: (_) {}),
          ),
        ),
      ),
    );

    await tester.pumpWidget(buildTabs(0));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(buildTabs(390));
    expect(tester.takeException(), isNull);
    expect(find.text('결제 번호'), findsOneWidget);
    expect(find.text('메뉴 · 품절'), findsOneWidget);
  });

  testWidgets('탭을 누르면 선택 배경이 슬라이드하고 재선택은 중복 통지하지 않는다', (tester) async {
    var selectedIndex = 0;
    var changes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 390,
              child: StatefulBuilder(
                builder: (context, setState) => BoothOperationTabs(
                  selectedIndex: selectedIndex,
                  onChanged: (index) {
                    setState(() {
                      selectedIndex = index;
                      changes++;
                    });
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final indicator = find.descendant(
      of: find.byType(AnimatedAlign),
      matching: find.byType(Container),
    );
    expect(tester.getRect(indicator), const Rect.fromLTWH(20, 4, 173, 40));
    expect(tester.getSize(find.byType(BoothOperationTabs)).height, 48);
    await tester.tap(find.text('메뉴 · 품절'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 125));
    expect(tester.getRect(indicator).left, greaterThan(20));
    expect(tester.getRect(indicator).left, lessThan(197));
    await tester.pumpAndSettle();
    expect(tester.getRect(indicator).left, 197);
    expect(selectedIndex, 1);
    expect(changes, 1);
    await tester.tap(find.text('메뉴 · 품절'));
    await tester.pumpAndSettle();
    expect(changes, 1);
    await tester.tap(find.text('결제 번호'));
    await tester.pumpAndSettle();
    expect(tester.getRect(indicator).left, 20);
    expect(selectedIndex, 0);
    expect(changes, 2);
    expect(tester.takeException(), isNull);
  });
}
