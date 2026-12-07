/// 반 인원 (`GET /classes/{id}/members`).
library;

/// 반 안에서의 역할.
enum ClassRole {
  classLeader('class_leader', '반장'),
  cashier('cashier', '캐셔'),
  student('student', '학생');

  const ClassRole(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ClassRole parse(String value) => values.firstWhere(
    (role) => role.apiValue == value,
    orElse: () => throw FormatException('알 수 없는 역할이에요: $value'),
  );
}

class ClassMember {
  const ClassMember({
    required this.userId,
    required this.name,
    required this.studentNo,
    required this.role,
    required this.verified,
  });

  factory ClassMember.fromJson(Map<String, Object?> json) => ClassMember(
    userId: json['userId']! as int,
    name: json['name']! as String,
    studentNo: json['studentNo'] as String? ?? '',
    role: ClassRole.parse(json['role']! as String),
    verified: json['verified']! as bool,
  );

  final int userId;
  final String name;
  final String studentNo;
  final ClassRole role;

  /// 반장 · 선생님이 우리 반 학생이 맞다고 확인했는지
  final bool verified;
}

/// 화면 위쪽 통계 세 칸.
class ClassSummary {
  const ClassSummary({
    required this.total,
    required this.verified,
    required this.cashiers,
  });

  factory ClassSummary.fromJson(Map<String, Object?> json) => ClassSummary(
    total: json['total']! as int,
    verified: json['verified']! as int,
    cashiers: json['cashiers']! as int,
  );

  final int total;
  final int verified;
  final int cashiers;

  int get unverified => total - verified;
}

class ClassRoster {
  const ClassRoster({
    required this.classId,
    required this.className,
    required this.summary,
    required this.members,
  });

  factory ClassRoster.fromJson(Map<String, Object?> json) {
    final schoolClass = json['class'];
    final summary = json['summary'];
    final members = json['members'];
    if (schoolClass is! Map<String, Object?> ||
        summary is! Map<String, Object?> ||
        members is! List) {
      throw const FormatException('반 인원 응답 모양이 달라요');
    }
    return ClassRoster(
      classId: schoolClass['id']! as int,
      className: schoolClass['name']! as String,
      summary: ClassSummary.fromJson(summary),
      members: [
        for (final item in members)
          ClassMember.fromJson(item as Map<String, Object?>),
      ],
    );
  }

  /// 한 사람이 바뀐 새 명단. 요약 숫자도 바뀐 만큼 고칩니다.
  ClassRoster replacing(ClassMember updated) {
    var verified = summary.verified;
    var cashiers = summary.cashiers;
    final next = [
      for (final member in members)
        if (member.userId == updated.userId) updated else member,
    ];
    for (final member in members) {
      if (member.userId != updated.userId) continue;
      verified += (updated.verified ? 1 : 0) - (member.verified ? 1 : 0);
      cashiers +=
          (updated.role == ClassRole.cashier ? 1 : 0) -
          (member.role == ClassRole.cashier ? 1 : 0);
    }
    return ClassRoster(
      classId: classId,
      className: className,
      summary: ClassSummary(
        total: summary.total,
        verified: verified,
        cashiers: cashiers,
      ),
      members: next,
    );
  }

  final int classId;

  /// 예: `2학년 3반`
  final String className;
  final ClassSummary summary;
  final List<ClassMember> members;
}
