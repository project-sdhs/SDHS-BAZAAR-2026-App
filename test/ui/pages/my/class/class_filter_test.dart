import 'package:bazaar_app/data/models/class_roster.dart';
import 'package:bazaar_app/state/class_member_logic.dart';
import 'package:bazaar_app/ui/components/basic/basic.dart';
import 'package:bazaar_app/ui/pages/my/class/class_members_page.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/class_fixtures.dart';

void main() {
  test('필터마다 맞는 인원만 남긴다', () {
    final members = ClassRoster.fromJson(rosterJson()).members;
    List<String> names(ClassMemberFilter filter) =>
        members.where(filter.accepts).map((m) => m.name).toList();

    expect(names(ClassMemberFilter.all), hasLength(6));
    expect(names(ClassMemberFilter.unverified), ['정하늘', '한지우']);
    expect(names(ClassMemberFilter.cashier), ['박도현', '김서연']);
  });

  testWidgets('칩에 인원수를 적고 누른 칩 하나만 선택한다', (tester) async {
    await tester.pumpWidget(
      classApp(
        classRepository((request) async => jsonResponse(rosterJson())),
        const ClassMembersPage(classId: 8),
      ),
    );
    await tester.pumpAndSettle();

    Iterable<String> selected() => tester
        .widgetList<AppChip>(find.byType(AppChip))
        .where((chip) => chip.selected)
        .map((chip) => chip.label);

    expect(find.text('전체 6'), findsOneWidget);
    expect(find.text('미확인 2'), findsOneWidget);
    expect(find.text('캐셔 2'), findsOneWidget);
    expect(selected(), ['전체 6']);

    await tester.tap(find.text('미확인 2'));
    await tester.pump();
    expect(selected(), ['미확인 2']);
  });
}
