import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../auth/auth_session.dart';
import '../models/auth_tokens.dart';
import '../models/my_user.dart';

/// 로그인 결과 (`POST /auth/social`).
class SignInResult {
  const SignInResult({required this.isNewUser, required this.user});

  /// 이번 로그인으로 회원이 새로 만들어졌는지
  final bool isNewUser;

  /// `GET /users/me` 와 같은 모양의 회원 정보
  final MyUser user;
}

/// 로그인 · 로그아웃 · 내 정보 서버 호출.
///
/// 받은 토큰은 [AuthSession] 에 넘겨 저장합니다. [ApiClient] 는 같은 [AuthSession] 을 `auth:` 로 받은 것을 넘깁니다.
class AuthRepository {
  AuthRepository(this._api, this._session, {String? platform})
    : platform = platform ?? _currentPlatform();

  final ApiClient _api;
  final AuthSession _session;

  /// 로그인한 기기 (`ios` · `android`). 서버가 Refresh 토큰에 적어 둡니다. 그 밖의 기기면 null.
  final String? platform;

  static String? _currentPlatform() => switch (defaultTargetPlatform) {
    TargetPlatform.iOS => 'ios',
    TargetPlatform.android => 'android',
    _ => null,
  };

  /// Google ID 토큰으로 로그인합니다 (`POST /auth/social`). 받은 토큰을 저장하고 결과를 돌려줍니다.
  ///
  /// Google 토큰을 서버가 확인하지 못하면 401 [ApiException] 을 던집니다.
  Future<SignInResult> signInWithGoogle(String idToken) =>
      _signIn('google', idToken);

  Future<SignInResult> _signIn(String provider, String token) async {
    final body = await _api.postJson(
      '/auth/social',
      body: {'provider': provider, 'token': token, 'platform': ?platform},
    );
    if (body is! Map<String, dynamic> ||
        body['user'] is! Map<String, dynamic>) {
      throw const FormatException('로그인 응답 모양이 달라요');
    }
    await _session.signIn(AuthTokens.fromJson(body));
    return SignInResult(
      isNewUser: body['isNewUser'] == true,
      user: MyUser(body['user'] as Map<String, dynamic>),
    );
  }

  /// 내 정보 (`GET /users/me`).
  Future<MyUser> me() async {
    final body = await _api.getJson('/users/me');
    if (body is! Map<String, dynamic>) {
      throw const FormatException('내 정보 응답 모양이 달라요');
    }
    return MyUser(body);
  }

  /// 로그아웃: 서버의 Refresh 토큰을 폐기하고(`POST /auth/logout`) 기기의 토큰을 지웁니다.
  ///
  /// 서버 호출이 실패해도(연결 끊김 등) 기기에서는 로그아웃합니다.
  Future<void> logout() async {
    await _session.restore();
    final refreshToken = _session.refreshToken;
    try {
      if (refreshToken != null) {
        await _api.postResponse(
          '/auth/logout',
          body: {'refreshToken': refreshToken},
        );
        // 보내는 사이 Access 토큰이 만료돼 갱신됐다면 Refresh 토큰도 새 것으로 바뀌었으니 그것도 폐기합니다.
        final rotated = _session.refreshToken;
        if (rotated != null && rotated != refreshToken) {
          await _api.postResponse(
            '/auth/logout',
            body: {'refreshToken': rotated},
          );
        }
      }
    } on ApiException catch (error) {
      debugPrint('로그아웃 요청 실패: $error');
    } on ApiNetworkException catch (error) {
      debugPrint('로그아웃 요청 실패: $error');
    } finally {
      await _session.signOut();
    }
  }

  /// 앱이 끝날 때 HTTP 연결을 닫습니다.
  void close() => _api.close();
}
