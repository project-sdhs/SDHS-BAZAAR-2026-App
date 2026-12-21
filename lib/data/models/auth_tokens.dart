/// 서버가 로그인 · 갱신 때 주는 토큰 한 쌍 (`POST /auth/social` · `POST /auth/refresh`).
///
/// Refresh 토큰은 한 번 쓰면 서버가 새 것으로 바꿔 줍니다(회전).
/// 그래서 응답을 받을 때마다 두 토큰을 모두 새로 저장합니다.
class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken});

  /// 응답에 두 토큰이 없으면 [FormatException] 을 던집니다.
  factory AuthTokens.fromJson(Map<String, Object?> json) {
    final accessToken = json['accessToken'];
    final refreshToken = json['refreshToken'];
    if (accessToken is! String ||
        accessToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty) {
      throw const FormatException('토큰 응답 모양이 달라요');
    }
    return AuthTokens(accessToken: accessToken, refreshToken: refreshToken);
  }

  /// `Authorization: Bearer <accessToken>` 으로 보냅니다. 30분 뒤 만료됩니다.
  final String accessToken;

  /// `/auth/refresh` · `/auth/logout` 본문에 보냅니다. 14일 뒤 만료됩니다.
  final String refreshToken;

  Map<String, Object?> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
  };
}
