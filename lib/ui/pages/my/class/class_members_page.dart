import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../data/api/api_client.dart';
import '../../../../data/models/class_roster.dart';
import '../../../../data/repositories/class_repository.dart';
import '../../../../state/class_member_logic.dart';
import '../../../components/basic/basic.dart';
import '../../../components/buttons/buttons.dart';
import '../../../components/feedback/feedback.dart';
import '../../../navigation/app_top_bar.dart';
import 'widgets/class_filter_chips.dart';
import 'widgets/class_member_row.dart';
import 'widgets/class_summary_header.dart';

/// 반 인원 화면 (`/my/class`). 반장과 담임 선생님이 우리 반 인원을 봅니다.
class ClassMembersPage extends StatefulWidget {
  const ClassMembersPage({
    super.key,
    required this.classId,
    this.canManageCashier = false,
  });

  final int classId;

  /// 캐셔 지정 · 해제는 반장만 할 수 있습니다.
  final bool canManageCashier;

  @override
  State<ClassMembersPage> createState() => _ClassMembersPageState();
}

class _ClassMembersPageState extends State<ClassMembersPage> {
  ClassRoster? _roster;
  Object? _error;
  ClassMemberFilter _filter = ClassMemberFilter.all;

  /// 지금 서버에 보내는 중인 사람 (같은 버튼을 두 번 누르지 않게)
  final Set<int> _busy = {};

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

  Future<void> _verify(ClassMember member) => _change(
    member,
    title: '우리 반 학생이 맞나요?',
    message: '${member.name} (${member.studentNo}) 학생을 확인해요.',
    confirmLabel: '확인',
    done: '${member.name} 학생을 확인했어요',
    request: () => _repository.verify(widget.classId, member.userId),
  );

  Future<void> _assignCashier(ClassMember member) => _change(
    member,
    title: '캐셔로 지정할까요?',
    message: '${member.name} 학생이 우리 반 부스를 운영할 수 있게 돼요.',
    confirmLabel: '지정',
    done: '${member.name} 학생을 캐셔로 지정했어요',
    request: () =>
        _repository.setRole(widget.classId, member.userId, ClassRole.cashier),
  );

  Future<void> _removeCashier(ClassMember member) => _change(
    member,
    title: '캐셔에서 해제할까요?',
    message: '${member.name} 학생은 더 이상 부스를 운영할 수 없어요.',
    confirmLabel: '해제',
    confirmVariant: AppButtonVariant.fillDanger,
    done: '${member.name} 학생을 캐셔에서 해제했어요',
    request: () =>
        _repository.setRole(widget.classId, member.userId, ClassRole.student),
  );

  /// 확인 창 → 서버 요청 → 명단과 요약 갱신 → 결과 안내.
  Future<void> _change(
    ClassMember member, {
    required String title,
    required String message,
    required String confirmLabel,
    required String done,
    required Future<ClassMember> Function() request,
    AppButtonVariant confirmVariant = AppButtonVariant.fillPrimary,
  }) async {
    final confirmed = await AppDialog.show(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      confirmVariant: confirmVariant,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy.add(member.userId));
    try {
      final updated = await request();
      if (!mounted) return;
      setState(() => _roster = _roster?.replacing(updated));
      AppToast.show(context, message: done);
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.show(
        context,
        type: AppToastType.error,
        message: error is ApiException
            ? error.message
            : '처리하지 못했어요. 다시 시도해 주세요',
      );
      // 다른 사람이 먼저 바꿨을 수 있으니 명단을 다시 읽습니다.
      if (error is ApiException && error.statusCode == 409) await _load();
    } finally {
      if (mounted) setState(() => _busy.remove(member.userId));
    }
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
    final members = roster.members.where(_filter.accepts).toList();
    return ListView(
      padding: const EdgeInsets.only(
        top: AppSpacing.s16,
        bottom: AppSpacing.s24,
      ),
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
        // 칩 아래 16 + 첫 줄의 위 여백 10 (디자인: 칩 끝에서 첫 원까지 26)
        const SizedBox(height: AppSpacing.s16),
        if (members.isEmpty)
          const AppEmptyState(title: '해당하는 인원이 없어요', message: '다른 칸을 골라 보세요')
        else
          for (final member in members)
            ClassMemberRow(
              key: ValueKey(member.userId),
              member: member,
              canManageCashier: widget.canManageCashier,
              busy: _busy.contains(member.userId),
              onVerify: () => _verify(member),
              onAssignCashier: () => _assignCashier(member),
              onRemoveCashier: () => _removeCashier(member),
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
