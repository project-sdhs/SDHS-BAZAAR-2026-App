import 'package:bazaar_app/core/theme/app_colors.dart';
import 'package:bazaar_app/data/models/class_roster.dart';
import 'package:bazaar_app/ui/components/basic/basic.dart';
import 'package:bazaar_app/ui/pages/my/class/class_members_page.dart';
import 'package:bazaar_app/ui/pages/my/class/widgets/class_summary_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/class_fixtures.dart';
import '../../../../support/pump_with_scale.dart';

void main() {
  test('응답을 모델로 읽고 모르는 역할이면 FormatException', () {
    final roster = ClassRoster.fromJson(rosterJson());
    expect(roster.className, '2학년 3반');
    expect(roster.summary.unverified, 2);
    expect(roster.members.first.role, ClassRole.classLeader);
    expect(
      () => ClassMember.fromJson(memberJson(1, 'a', 'boss')),
      throwsA(isA<FormatException>()),
    );
  });

  testWidgets('반 이름 · 확인 인원 · 통계 3칸을 보여 준다', (tester) async {
    String? path;
    await tester.pumpWidget(
      classApp(
        classRepository((request) async {
          path = request.url.path;
          return jsonResponse(rosterJson());
        }),
        const ClassMembersPage(classId: 8),
      ),
    );
    expect(find.byType(AppSkeleton), findsWidgets);
    await tester.pumpAndSettle();

    expect(path, '/classes/8/members');
    expect(find.text('2학년 3반'), findsOneWidget);
    expect(find.text('6명 중 4명이 확인됐어요'), findsOneWidget);
    for (final label in ['전체', '확인', '캐셔']) {
      expect(
        find.descendant(
          of: find.byType(ClassSummaryHeader),
          matching: find.text(label),
        ),
        findsOneWidget,
      );
    }
    expect(tester.widget<Text>(find.text('4')).style!.color, AppColors.primary);
  });

  testWidgets('통계 칸 안: 이름과 숫자 사이 6 · 숫자 줄 높이 30 (디자인)', (tester) async {
    await tester.pumpWidget(
      classApp(
        classRepository((request) async => jsonResponse(rosterJson())),
        const ClassMembersPage(classId: 8),
      ),
    );
    await tester.pumpAndSettle();

    final label = tester.getRect(
      find.descendant(
        of: find.byType(ClassSummaryHeader),
        matching: find.text('전체'),
      ),
    );
    final number = tester.getRect(find.text('6').first);
    final style = tester.widget<Text>(find.text('6').first).style!;
    expect(number.top - label.bottom, 6);
    expect(style.fontSize! * style.height!, closeTo(30, 0.001));
    expect(number.height, closeTo(30, 0.5));
  });

  testWidgets('불러오지 못하면 안내하고 다시 시도한다', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      classApp(
        classRepository((request) async {
          calls++;
          return calls == 1
              ? jsonResponse({'code': 'UNKNOWN', 'message': 'x'}, 500)
              : jsonResponse(rosterJson());
        }),
        const ClassMembersPage(classId: 8),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('반 인원을 불러오지 못했어요'), findsOneWidget);

    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('2학년 3반'), findsOneWidget);
  });

  testWidgets('권한이 없으면(403) 누가 볼 수 있는지 알려 준다', (tester) async {
    await tester.pumpWidget(
      classApp(
        classRepository(
          (request) async =>
              jsonResponse({'code': 'FORBIDDEN', 'message': 'x'}, 403),
        ),
        const ClassMembersPage(classId: 8),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('볼 수 있는 권한이 없어요'), findsOneWidget);
    expect(find.text('다시 시도'), findsNothing);
  });

  for (final scale in kTextScales) {
    testWidgets('글자 $scale 배 · 너비 320 에서 요약이 넘치지 않는다', (tester) async {
      await pumpWithScale(
        tester,
        const Scaffold(
          body: ClassSummaryHeader(
            className: '2학년 3반',
            summary: ClassSummary(total: 9999, verified: 9999, cashiers: 9999),
          ),
        ),
        scale: scale,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
