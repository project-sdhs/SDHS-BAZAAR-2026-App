import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/auth_tokens.dart';
import 'token_storage.dart';

/// 로그인 토큰을 들고 있다가 요청에 붙이고, 만료되면 새로 받아 오는 곳.
///
/// 앱 전체에 하나만 만들고(`BazaarApp`), 로그인이 필요한 모든 [ApiClient] 에 `auth:` 로 넘깁니다.
///
/// - 토큰은 [TokenStorage](기기 보안 저장소)에 두고, 앱을 다시 켜면 [restore] 로 읽습니다.
/// - Access 토큰이 만료되면(401 `TOKEN_EXPIRED`) [ApiClient] 가 [refresh] 를 부릅니다.
///   여러 요청이 한꺼번에 만료돼도 `/auth/refresh` 는 한 번만 보냅니다.
///   Refresh 토큰은 한 번 쓰면 바뀌어서, 같은 토큰을 두 번 보내면 서버가 탈취로 보고 로그인을 모두 끊습니다.
/// - 갱신이 거절되거나 로그아웃하면 토큰을 지우고 [sessionEnded] 가 true 가 됩니다.
///   라우터가 이를 보고 로그인 화면으로 보냅니다.
class AuthSession extends ChangeNotifier {
  /// 부를 때는 `AuthSession(storage: SecureTokenStorage())` 처럼 `storage:` 로 넘깁니다.
  AuthSession({required this._storage, ApiClient? api})
    : _api = api ?? ApiClient();

  final TokenStorage _storage;

  /// `/auth/refresh` 를 보내는 클라이언트 (토큰을 붙이지 않음)
  final ApiClient _api;

  AuthTokens? _tokens;
  Future<void>? _restoring;
  Future<String>? _refreshing;
  bool _sessionEnded = false;
  bool _disposed = false;

  /// 토큰이 있는지. [restore] 가 끝나기 전에는 false 입니다.
  bool get isSignedIn => _tokens != null;

  /// 로그인돼 있다가 끝났는지 (로그아웃 · 갱신 거절). 다시 로그인하면 false 로 돌아갑니다.
  bool get sessionEnded => _sessionEnded;

  /// 지금 Refresh 토큰 (`/auth/logout` 본문). 로그인하지 않았으면 null.
  String? get refreshToken => _tokens?.refreshToken;

  /// 기기에 저장된 토큰을 읽습니다. 여러 번 불러도 한 번만 읽습니다.
  ///
  /// 읽지 못하면(저장소 키 손상 등) 로그인하지 않은 것으로 봅니다.
  Future<void> restore() => _restoring ??= _restore();

  Future<void> _restore() async {
    final AuthTokens? stored;
    try {
      stored = await _storage.read();
    } catch (error) {
      debugPrint('저장된 로그인 정보를 읽지 못했어요: $error');
      return;
    }
    // 읽는 사이 로그인하거나 로그아웃했으면 그 상태를 그대로 둡니다.
    if (_tokens == null && !_sessionEnded) _tokens = stored;
  }

  /// 요청에 붙일 Access 토큰. 로그인하지 않았으면 null.
  Future<String?> accessToken() async {
    await restore();
    return _tokens?.accessToken;
  }

  /// 로그인 성공 (`POST /auth/social` 응답): 토큰을 저장합니다.
  Future<void> signIn(AuthTokens tokens) async {
    await restore();
    _tokens = tokens;
    _sessionEnded = false;
    _notify();
    await _save(tokens);
  }

  /// 로그아웃: 기기의 토큰을 지웁니다. 서버의 Refresh 토큰 폐기는 `AuthRepository.logout` 이 합니다.
  Future<void> signOut() async {
    await restore();
    await _end();
  }

  /// Access 토큰이 만료됐을 때(401 `TOKEN_EXPIRED`) 새 Access 토큰을 받아 돌려줍니다.
  ///
  /// - [expiredAccessToken] 은 만료 응답을 받은 요청에 붙였던 토큰입니다.
  ///   그사이 다른 요청이 이미 갱신했으면 서버에 다시 묻지 않고 새 토큰을 바로 돌려줍니다.
  /// - 갱신하는 중에 또 부르면 같은 결과를 기다립니다 (`/auth/refresh` 는 한 번만).
  /// - 서버가 거절하면(429 를 뺀 4xx) 토큰을 지우고 [SessionExpiredException] 을 던집니다.
  /// - 응답을 받지 못했거나 429 · 5xx 면 토큰을 그대로 두고 그 예외를 던집니다 (다음 요청 때 다시 갱신).
  Future<String> refresh(String expiredAccessToken) {
    final current = _tokens;
    if (current == null) {
      return Future.error(const SessionExpiredException());
    }
    if (current.accessToken != expiredAccessToken) {
      return Future.value(current.accessToken);
    }
    return _refreshing ??= _refresh(current)
        .whenComplete(() => _refreshing = null);
  }

  Future<String> _refresh(AuthTokens current) async {
    final Object? body;
    try {
      body = await _api.postJson(
        '/auth/refresh',
        body: {'refreshToken': current.refreshToken},
      );
    } on ApiException catch (error) {
      // 429 · 5xx 는 서버가 잠깐 바쁜 것이라 로그인은 그대로 둡니다.
      if (error.statusCode == 429 || error.statusCode >= 500) rethrow;
      await _end(current);
      throw SessionExpiredException.from(error);
    }
    if (body is! Map<String, Object?>) {
      throw const FormatException('토큰 갱신 응답 모양이 달라요');
    }
    final tokens = AuthTokens.fromJson(body);
    // 갱신하는 사이 로그아웃했으면 되살리지 않습니다.
    if (!identical(_tokens, current)) throw const SessionExpiredException();
    _tokens = tokens;
    await _save(tokens);
    return tokens.accessToken;
  }

  /// [usedAccessToken] 을 붙인 요청이 만료가 아닌 401 을 받았을 때 (위조 · 탈퇴한 계정 등).
  ///
  /// 그사이 토큰이 바뀌지 않았으면 로그인을 끝냅니다.
  Future<void> expire(String usedAccessToken) async {
    final current = _tokens;
    if (current == null || current.accessToken != usedAccessToken) return;
    await _end(current);
  }

  /// 로그인을 끝냅니다. [expected] 를 주면 지금 토큰이 그것일 때만 끝냅니다.
  Future<void> _end([AuthTokens? expected]) async {
    if (expected != null && !identical(_tokens, expected)) return;
    _tokens = null;
    _sessionEnded = true;
    _notify();
    try {
      await _storage.clear();
    } catch (error) {
      debugPrint('저장된 로그인 정보를 지우지 못했어요: $error');
    }
  }

  /// 토큰을 기기에 저장합니다. 실패해도 이번 실행 동안은 메모리의 토큰으로 계속 씁니다.
  Future<void> _save(AuthTokens tokens) async {
    try {
      await _storage.write(tokens);
    } catch (error) {
      debugPrint('로그인 정보를 저장하지 못했어요: $error');
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _api.close();
    super.dispose();
  }
}
