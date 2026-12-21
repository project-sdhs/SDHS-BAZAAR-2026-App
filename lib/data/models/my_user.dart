/// GET /users/me 및 로그인 응답의 운영 부스 항목입니다.
/// 부스 식별자는 사용자 응답의 boothId를 사용합니다.
class OperatingBooth {
  const OperatingBooth({
    required this.boothId,
    required this.name,
    required this.role,
  });

  final int boothId;
  final String name;
  final String role;

  factory OperatingBooth.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['boothId'] is! int ||
        (value['boothId']! as int) <= 0 ||
        value['name'] is! String ||
        value['role'] is! String) {
      throw const FormatException('운영 부스 응답 형식이 올바르지 않아요');
    }
    return OperatingBooth(
      boothId: value['boothId']! as int,
      name: value['name']! as String,
      role: value['role']! as String,
    );
  }
}

class MyUser {
  const MyUser(this.json);
  final Map<String, dynamic> json;
  String get name => json['name'] as String;
  String get role => json['role'] as String;
  bool get isGuest => json['accountType'] == 'visitor';
  String get provider => json['provider'] as String? ?? '';
  String get studentNo => json['studentNo']?.toString() ?? '';
  String get depositCode => json['depositCode'] as String? ?? '';
  Map<String, dynamic> get schoolClass =>
      json['class'] as Map<String, dynamic>? ?? const {};
  List<OperatingBooth> get operatingBooths => List.unmodifiable(
    (json['operatingBooths'] as List? ?? const []).map(OperatingBooth.fromJson),
  );
  bool get canViewClass =>
      !isGuest && (role == 'class_leader' || role == 'teacher');
  bool get canOperate =>
      !isGuest &&
      (role == 'cashier' || role == 'class_leader') &&
      operatingBooths.isNotEmpty;
  String get roleLabel => isGuest
      ? '방문객'
      : switch (role) {
          'class_leader' => '반장',
          'teacher' => '선생님',
          'cashier' => '캐셔',
          _ => '학생',
        };
  String get description => isGuest
      ? '${provider == 'kakao' ? '카카오' : provider}로 로그인 · 입금 코드 $depositCode'
      : '${schoolClass['grade']}학년 ${schoolClass['number']}반 · 학번 $studentNo';
}

const mockStudent = MyUser({
  'name': '이재원',
  'role': 'class_leader',
  'accountType': 'student',
  'provider': 'school',
  'studentNo': '2205',
  'depositCode': null,
  'class': {'grade': 2, 'number': 3},
  'operatingBooths': [
    {'boothId': 23, 'name': '2-3 타코야끼', 'role': 'class_leader'},
  ],
});
const mockVisitor = MyUser({
  'name': '방문객',
  'role': 'visitor',
  'accountType': 'visitor',
  'provider': 'kakao',
  'studentNo': null,
  'depositCode': 'V3071',
  'class': null,
  'operatingBooths': [],
});
