import '../api/api_client.dart';
import '../models/class_roster.dart';

/// 반 인원 서버 호출.
class ClassRepository {
  ClassRepository(this._api);

  final ApiClient _api;

  /// 앱이 끝날 때 HTTP 연결을 닫습니다.
  void close() => _api.close();

  /// 반 인원과 요약 (`GET /classes/{id}/members`). 순서는 서버가 준 그대로입니다.
  ///
  /// 응답 모양이 다르면 [FormatException] 을 던집니다.
  Future<ClassRoster> roster(int classId) async {
    final body = await _api.getJson('/classes/$classId/members');
    if (body is! Map<String, Object?>) {
      throw const FormatException('반 인원 응답 모양이 달라요');
    }
    return ClassRoster.fromJson(body);
  }

  /// 캐셔 지정 · 해제 (`POST /classes/{id}/members/{userId}/role`). 반장만 할 수 있습니다.
  Future<ClassMember> setRole(int classId, int userId, ClassRole role) async =>
      _member(
        await _api.postJson(
          '/classes/$classId/members/$userId/role',
          body: {'role': role.apiValue},
        ),
      );

  /// 우리 반 학생 확인 (`POST /classes/{id}/members/{userId}/verify`).
  Future<ClassMember> verify(int classId, int userId) async =>
      _member(await _api.postJson('/classes/$classId/members/$userId/verify'));

  ClassMember _member(Object? body) {
    if (body is! Map<String, Object?>) {
      throw const FormatException('반 인원 응답 모양이 달라요');
    }
    return ClassMember.fromJson(body);
  }
}
