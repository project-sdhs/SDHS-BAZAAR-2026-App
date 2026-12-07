import '../data/models/class_roster.dart';

/// 반 인원 목록을 거르는 칩 (APP-68).
enum ClassMemberFilter {
  all('전체'),
  unverified('미확인'),
  cashier('캐셔');

  const ClassMemberFilter(this.label);

  final String label;

  bool accepts(ClassMember member) => switch (this) {
    all => true,
    unverified => !member.verified,
    cashier => member.role == ClassRole.cashier,
  };

  /// 칩에 함께 적는 인원수.
  int countIn(ClassSummary summary) => switch (this) {
    all => summary.total,
    unverified => summary.unverified,
    cashier => summary.cashiers,
  };
}
