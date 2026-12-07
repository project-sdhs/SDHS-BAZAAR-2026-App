import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../data/models/class_roster.dart';
import '../../../../../state/class_member_logic.dart';
import '../../../../components/basic/basic.dart';

/// `전체 N · 미확인 N · 캐셔 N` 칩 한 줄 (APP-68). 하나만 선택되며 선택은 부모가 들고 있습니다.
class ClassFilterChips extends StatelessWidget {
  const ClassFilterChips({
    super.key,
    required this.summary,
    required this.value,
    required this.onChanged,
  });

  final ClassSummary summary;
  final ClassMemberFilter value;
  final ValueChanged<ClassMemberFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
      ),
      child: Row(
        spacing: AppSpacing.s8,
        children: [
          for (final filter in ClassMemberFilter.values)
            AppChip(
              '${filter.label} ${filter.countIn(summary)}',
              selected: filter == value,
              onSelected: (_) => onChanged(filter),
            ),
        ],
      ),
    );
  }
}
