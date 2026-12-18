import 'dart:convert';

import 'package:bazaar_app/data/auth/google_login.dart';
import 'package:bazaar_app/data/models/auth_tokens.dart';
import 'package:http/http.dart' as http;

/// 처음 로그인했을 때의 토큰
const signedInTokens = AuthTokens(
  accessToken: 'access-1',
  refreshToken: 'refresh-1',
);

/// 서버 `POST /auth/social` · `POST /auth/refresh` 응답의 토큰 묶음
Map<String, Object?> tokenJson(String access, String refresh) => {
  'accessToken': access,
  'accessTokenExpiresIn': 1800,
  'refreshToken': refresh,
  'refreshTokenExpiresIn': 1209600,
  'tokenType': 'Bearer',
};

/// `POST /auth/social` 응답 (user 는 `GET /users/me` 와 같은 모양)
Map<String, Object?> socialLoginJson({bool isNewUser = false}) => {
  ...tokenJson('access-1', 'refresh-1'),
  'isNewUser': isNewUser,
  'user': {
    'id': 1042,
    'name': '이재원',
    'provider': 'google',
    'accountType': 'student',
    'role': 'class_leader',
    'studentNo': '2205',
    'depositCode': null,
    'class': {'id': 8, 'grade': 2, 'classNo': 3, 'name': '2학년 3반'},
    'operatingBooths': <Object>[],
  },
};

/// JSON 응답 (한글이 깨지지 않도록 charset 을 붙임)
http.Response jsonResponse(Object? body, [int status = 200]) => http.Response(
  body == null ? '' : jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// 서버 에러 응답 `{code, message, requestId}`
http.Response errorResponse(int status, String code, [String message = '']) =>
    jsonResponse({
      'code': code,
      'message': message,
      'requestId': 'req-1',
    }, status);

/// 정해 둔 ID 토큰(또는 오류)을 돌려주는 Google 로그인 (테스트용). 부른 횟수는 [calls].
class FakeGoogleLogin implements GoogleLogin {
  FakeGoogleLogin({this.idTokenValue = 'google-id-token', this.error});

  /// 돌려줄 ID 토큰. null 이면 사용자가 창을 닫은 것.
  final String? idTokenValue;

  /// 주면 이 예외를 던집니다.
  final Object? error;

  int calls = 0;

  @override
  Future<String?> idToken() async {
    calls++;
    if (error case final error?) throw error;
    return idTokenValue;
  }
}
