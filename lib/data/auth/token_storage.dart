import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/auth_tokens.dart';

/// 로그인 토큰을 기기에 보관하는 곳. `AuthSession` 만 씁니다.
abstract interface class TokenStorage {
  /// 저장된 토큰. 없으면 null.
  Future<AuthTokens?> read();

  Future<void> write(AuthTokens tokens);

  Future<void> clear();
}

/// 기기 보안 저장소 (iOS 키체인 · Android 키스토어로 암호화).
///
/// 두 토큰을 JSON 하나로 묶어 한 키에 저장합니다.
/// 따로 저장하면 하나만 바뀐 채로 앱이 꺼질 수 있어서입니다.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  ]) : _storage = storage;

  final FlutterSecureStorage _storage;

  static const String _key = 'auth.tokens';

  @override
  Future<AuthTokens?> read() async {
    final text = await _storage.read(key: _key);
    if (text == null) return null;
    try {
      final json = jsonDecode(text);
      return json is Map<String, Object?> ? AuthTokens.fromJson(json) : null;
    } on FormatException {
      // 모양이 깨진 값은 없는 것으로 봅니다 (다시 로그인하면 덮어씀).
      return null;
    }
  }

  @override
  Future<void> write(AuthTokens tokens) =>
      _storage.write(key: _key, value: jsonEncode(tokens.toJson()));

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

/// 앱을 끄면 사라지는 저장소 (테스트 · 미리보기용).
class MemoryTokenStorage implements TokenStorage {
  MemoryTokenStorage([this.tokens]);

  /// 지금 저장된 토큰. 테스트에서 직접 확인합니다.
  AuthTokens? tokens;

  @override
  Future<AuthTokens?> read() async => tokens;

  @override
  Future<void> write(AuthTokens tokens) async => this.tokens = tokens;

  @override
  Future<void> clear() async => tokens = null;
}
