import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/constants/google_client_ids.dart';

/// Google 계정 선택 창을 띄우고, 서버(`POST /auth/social`)에 보낼 ID 토큰을 받아 옵니다.
///
/// 테스트에서는 가짜 구현을 `AppProviders(googleLogin: ...)` 로 넘깁니다.
abstract interface class GoogleLogin {
  /// 고른 계정의 ID 토큰. 사용자가 창을 닫으면 null, 그 밖의 실패는 [GoogleLoginException].
  Future<String?> idToken();
}

/// Google 로그인에 실패했을 때 (설정 오류 · 네트워크 등). [message] 는 화면에 그대로 보여 줍니다.
class GoogleLoginException implements Exception {
  const GoogleLoginException([
    this.message = 'Google 로그인에 실패했어요. 잠시 뒤 다시 시도해 주세요.',
  ]);

  final String message;

  @override
  String toString() => 'GoogleLoginException: $message';
}

/// `google_sign_in` 플러그인으로 로그인합니다.
class PluginGoogleLogin implements GoogleLogin {
  const PluginGoogleLogin();

  /// `initialize` 는 앱에서 한 번만 불러야 해서, 모든 인스턴스가 결과를 함께 씁니다.
  static Future<void>? _initialized;

  static Future<void> _initialize() => _initialized ??= _doInitialize();

  static Future<void> _doInitialize() async {
    try {
      await GoogleSignIn.instance.initialize(
        // iOS 는 앱 클라이언트 ID 가 필요하고, Android 는 패키지 이름 + 서명 SHA-1 로 앱을 알아봅니다.
        clientId: defaultTargetPlatform == TargetPlatform.iOS
            ? GoogleClientIds.ios
            : null,
        // 서버가 ID 토큰의 audience 로 확인하는 웹 클라이언트 ID
        serverClientId: GoogleClientIds.web,
      );
    } catch (_) {
      // 실패하면 다음에 누를 때 다시 시도합니다.
      _initialized = null;
      rethrow;
    }
  }

  @override
  Future<String?> idToken() async {
    try {
      await _initialize();
    } catch (error) {
      debugPrint('Google 로그인 준비 실패: $error');
      throw const GoogleLoginException();
    }
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const GoogleLoginException('Google 계정 정보를 받지 못했어요. 다시 시도해 주세요.');
      }
      return idToken;
    } on GoogleSignInException catch (error) {
      // Android 는 설정이 틀려도(SHA-1 · 패키지 이름) "취소" 로 올 때가 있어 로그를 남깁니다.
      debugPrint('Google 로그인 실패: $error');
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      throw const GoogleLoginException();
    }
  }
}
