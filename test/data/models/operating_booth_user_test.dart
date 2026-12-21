import 'package:bazaar_app/data/models/my_user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('운영 부스를 최신 boothId·name·role 필드로 읽는다', () {
    final user = MyUser({
      'role': 'cashier',
      'accountType': 'student',
      'operatingBooths': [
        {'boothId': 23, 'name': '2-3 타코야끼', 'role': 'cashier'},
        {'boothId': 42, 'name': '특별 부스', 'role': 'cashier'},
      ],
    });
    expect(user.canOperate, isTrue);
    expect(user.operatingBooths.map((booth) => booth.boothId), [23, 42]);
    expect(user.operatingBooths.first.name, '2-3 타코야끼');
    expect(user.operatingBooths.first.role, 'cashier');
  });

  test('샘플도 서버와 같은 boothId·name·role을 사용한다', () {
    final source = (mockStudent.json['operatingBooths']! as List).first as Map;
    expect(source.containsKey('id'), isFalse);
    expect(source['boothId'], 23);
    expect(source['role'], isA<String>());
    expect(mockStudent.operatingBooths.single.boothId, 23);
    expect(mockStudent.canOperate, isTrue);
  });

  test('예전 id 필드를 boothId로 추측하지 않는다', () {
    expect(
      () =>
          OperatingBooth.fromJson({'id': 23, 'name': '부스', 'role': 'cashier'}),
      throwsFormatException,
    );
  });

  test('운영 부스가 없거나 운영 권한이 없으면 기존 권한 판정을 유지한다', () {
    expect(
      const MyUser({
        'role': 'cashier',
        'accountType': 'student',
        'operatingBooths': [],
      }).canOperate,
      isFalse,
    );
    expect(
      const MyUser({
        'role': 'student',
        'accountType': 'student',
        'operatingBooths': [
          {'boothId': 23, 'name': '부스', 'role': 'cashier'},
        ],
      }).canOperate,
      isFalse,
    );
    expect(mockVisitor.canOperate, isFalse);
  });
}
