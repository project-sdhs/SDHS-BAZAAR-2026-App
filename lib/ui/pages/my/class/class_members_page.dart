import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../data/api/api_client.dart';
import '../../../../data/models/class_roster.dart';
import '../../../../data/repositories/class_repository.dart';
import '../../../../state/class_member_logic.dart';
import '../../../components/basic/basic.dart';
import '../../../components/feedback/feedback.dart';
import '../../../navigation/app_top_bar.dart';
import 'widgets/class_filter_chips.dart';
import 'widgets/class_summary_header.dart';

/// 반 인원 화면 (`/my/class`). 반장과 담임 선생님이 우리 반 인원을 봅니다.
class ClassMembersPage extends StatefulWidget {
  const ClassMembersPage({super.key, required this.classId});

  final int classId;

  @override
  State<ClassMembersPage> createState() => _ClassMembersPageState();
}

class _ClassMembersPageState extends State<ClassMembersPage> {
  ClassRoster? _roster;
  Object? _error;
  ClassMemberFilter _filter = ClassMemberFilter.all;

  ClassRepository get _repository => context.read<ClassRepository>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final roster = await _repository.roster(widget.classId);
      if (!mounted) return;
      setState(() {
        _roster = roster;
        _error = null;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    }
  }

  void _retry() {
    setState(() => _error = null);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppTopBar(),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    final roster = _roster;
    if (roster == null) {
      final error = _error;
      if (error == null) return const _LoadingRoster();
      final forbidden = error is ApiException && error.statusCode == 403;
      return ListView(
        children: [
          AppEmptyState(
            title: forbidden ? '볼 수 있는 권한이 없어요' : '반 인원을 불러오지 못했어요',
            message: forbidden ? '반장과 담임 선생님만 볼 수 있어요' : '잠시 뒤에 다시 시도해 주세요',
            icon: forbidden ? Icons.lock_outline : Icons.wifi_off,
            actionLabel: forbidden ? null : '다시 시도',
            onAction: forbidden ? null : _retry,
          ),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: AppSpacing.s16),
      children: [
        ClassSummaryHeader(
          className: roster.className,
          summary: roster.summary,
        ),
        const SizedBox(height: AppSpacing.s24),
        ClassFilterChips(
          summary: roster.summary,
          value: _filter,
          onChanged: (filter) => setState(() => _filter = filter),
        ),
      ],
    );
  }
}

class _LoadingRoster extends StatelessWidget {
  const _LoadingRoster();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
      children: const [
        AppSkeleton(width: 140, height: 32, radius: 8),
        SizedBox(height: AppSpacing.s6),
        AppSkeleton(width: 220, height: 24, radius: 8),
        SizedBox(height: AppSpacing.s24),
        AppSkeleton(height: 85, radius: AppRadius.r14),
      ],
    );
  }
}
