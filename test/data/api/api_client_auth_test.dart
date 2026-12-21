import 'dart:async';
import 'dart:convert';

import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/auth/auth_session.dart';
import 'package:bazaar_app/data/auth/token_storage.dart';
import 'package:bazaar_app/data/models/auth_tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/auth_fixtures.dart';

typedef _Signed = ({
  ApiClient api,
  AuthSession session,
  MemoryTokenStorage storage,
});

/// [tokens] 로 로그인된 세션과, 그 세션으로 토큰을 붙이는 ApiClient. 서버는 [server] 가 대신합니다.
_Signed _signedIn(
  Future<http.Response> Function(http.Request request) server, {
  AuthTokens? tokens = signedInTokens,
}) {
  final client = MockClient(server);
  final storage = MemoryTokenStorage(tokens);
  final session = AuthSession(
    storage: storage,
    api: ApiClient(baseUrl: 'http://test', httpClient: client),
  );
  addTearDown(session.dispose);
  return (
    api: ApiClient(baseUrl: 'http://test', httpClient: client, auth: session),
    session: session,
    storage: storage,
  );
}

/// Access 토큰이 `access-2` 일 때만 받아 주고, 그 밖에는 401 TOKEN_EXPIRED 인 서버.
/// `/auth/refresh` 는 [refresh] 가 답합니다.
Future<http.Response> Function(http.Request) _expiringServer({
  required Future<http.Response> Function(http.Request request) refresh,
}) => (request) async {
  if (request.url.path == '/auth/refresh') return refresh(request);
  if (request.headers['Authorization'] == 'Bearer access-2') {
    return jsonResponse({'path': request.url.path});
  }
  return errorResponse(401, 'TOKEN_EXPIRED', 'Access 토큰이 만료됐어요.');
};

void main() {
  test('로그인했으면 모든 요청에 Authorization: Bearer <Access 토큰> 을 붙인다', () async {
    final seen = <String?>[];
    final (:api, session: _, storage: _) = _signedIn((request) async {
      seen.add(request.headers['Authorization']);
      expect(request.headers['Idempotency-Key'], 'key-1');
      return jsonResponse({'ok': true});
    });

    await api.getJson('/users/me', headers: {'Idempotency-Key': 'key-1'});
    await api.postJson(
      '/payments',
      body: {'amount': 1},
      headers: {'Idempotency-Key': 'key-1'},
    );

    expect(seen, ['Bearer access-1', 'Bearer access-1']);
  });

  test('로그인 전이거나 auth 가 없는 클라이언트는 Authorization 을 붙이지 않는다', () async {
    final seen = <String?>[];
    Future<http.Response> server(http.Request request) async {
      seen.add(request.headers['Authorization']);
      return jsonResponse({'ok': true});
    }

    final (:api, session: _, storage: _) = _signedIn(server, tokens: null);
    await api.getJson('/settings/public');
    await ApiClient(
      baseUrl: 'http://test',
      httpClient: MockClient(server),
    ).getJson('/settings/public');

    expect(seen, [null, null]);
  });

  test('401 TOKEN_EXPIRED 면 한 번 갱신하고 같은 요청을 새 토큰으로 한 번 다시 보낸다', () async {
    final sent = <String>[];
    final (:api, :session, :storage) = _signedIn((request) async {
      sent.add(
        '${request.method} ${request.url.path} '
        '${request.headers['Authorization']}',
      );
      if (request.url.path == '/payments') {
        // 다시 보낼 때도 본문과 Idempotency-Key 가 그대로여야 합니다.
        expect(jsonDecode(request.body), {'amount': 4800});
        expect(request.headers['Idempotency-Key'], 'key-1');
      }
      return _expiringServer(
        refresh: (request) async {
          expect(jsonDecode(request.body), {'refreshToken': 'refresh-1'});
          return jsonResponse(tokenJson('access-2', 'refresh-2'));
        },
      )(request);
    });

    final response = await api.postResponse(
      '/payments',
      body: {'amount': 4800},
      headers: {'Idempotency-Key': 'key-1'},
    );

    expect(response.body, {'path': '/payments'});
    expect(sent, [
      'POST /payments Bearer access-1',
      'POST /auth/refresh null',
      'POST /payments Bearer access-2',
    ]);
    // Refresh 토큰은 회전하므로 새 것으로 저장합니다.
    expect(storage.tokens!.accessToken, 'access-2');
    expect(storage.tokens!.refreshToken, 'refresh-2');
    expect(session.isSignedIn, isTrue);
  });

  test('두 요청이 동시에 만료돼도 /auth/refresh 는 한 번만 보내고 둘 다 새 토큰으로 다시 보낸다', () async {
    var expiredResponses = 0;
    var refreshCalls = 0;
    final releaseRefresh = Completer<void>();
    final (:api, session: _, :storage) = _signedIn((request) async {
      final response = await _expiringServer(
        refresh: (_) async {
          refreshCalls++;
          await releaseRefresh.future;
          return jsonResponse(tokenJson('access-2', 'refresh-2'));
        },
      )(request);
      if (response.statusCode == 401) expiredResponses++;
      return response;
    });

    final credit = api.getJson('/me/credit');
    final booths = api.getJson('/booths');
    // 두 요청이 모두 만료 응답을 받고, 아직 끝나지 않은 갱신을 기다리는 상태로 만듭니다.
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(expiredResponses, 2);
    expect(refreshCalls, 1);

    releaseRefresh.complete();
    expect(await credit, {'path': '/me/credit'});
    expect(await booths, {'path': '/booths'});
    expect(refreshCalls, 1);
    expect(storage.tokens!.refreshToken, 'refresh-2');
  });

  test('이미 다른 요청이 갱신했으면 서버에 다시 묻지 않고 새 토큰으로 다시 보낸다', () async {
    var refreshCalls = 0;
    final (:api, session: _, storage: _) = _signedIn(
      _expiringServer(
        refresh: (_) async {
          refreshCalls++;
          return jsonResponse(tokenJson('access-2', 'refresh-2'));
        },
      ),
    );

    await api.getJson('/me/credit');
    await api.getJson('/booths');

    expect(refreshCalls, 1);
  });

  test('갱신이 거절되면 토큰을 지우고 로그아웃을 알린다 (SessionExpiredException)', () async {
    final (:api, :session, :storage) = _signedIn(
      _expiringServer(
        refresh: (_) async =>
            errorResponse(401, 'UNAUTHORIZED', '로그인이 만료됐어요. 다시 로그인해 주세요.'),
      ),
    );
    var notified = 0;
    session.addListener(() => notified++);

    await expectLater(
      api.getJson('/users/me'),
      throwsA(
        isA<SessionExpiredException>()
            .having((e) => e.statusCode, 'statusCode', 401)
            .having((e) => e.message, 'message', '로그인이 만료됐어요. 다시 로그인해 주세요.'),
      ),
    );

    expect(storage.tokens, isNull);
    expect(session.isSignedIn, isFalse);
    expect(session.sessionEnded, isTrue);
    expect(notified, 1);
  });

  test('만료가 아닌 401 은 갱신하지 않고 바로 로그아웃한다', () async {
    var refreshCalls = 0;
    final (:api, :session, :storage) = _signedIn((request) async {
      if (request.url.path == '/auth/refresh') refreshCalls++;
      return errorResponse(401, 'UNAUTHORIZED', '없거나 탈퇴한 계정이에요. 다시 로그인해 주세요.');
    });

    await expectLater(
      api.getJson('/users/me'),
      throwsA(
        isA<SessionExpiredException>().having(
          (e) => e.message,
          'message',
          '없거나 탈퇴한 계정이에요. 다시 로그인해 주세요.',
        ),
      ),
    );

    expect(refreshCalls, 0);
    expect(storage.tokens, isNull);
    expect(session.sessionEnded, isTrue);
  });

  test('다시 보낸 요청도 401 이면 또 갱신하지 않고 로그아웃한다', () async {
    var refreshCalls = 0;
    final (:api, :session, storage: _) = _signedIn((request) async {
      if (request.url.path == '/auth/refresh') {
        refreshCalls++;
        return jsonResponse(tokenJson('access-2', 'refresh-2'));
      }
      return errorResponse(401, 'TOKEN_EXPIRED');
    });

    await expectLater(
      api.getJson('/users/me'),
      throwsA(isA<SessionExpiredException>()),
    );

    expect(refreshCalls, 1);
    expect(session.isSignedIn, isFalse);
  });

  test('갱신 응답을 받지 못하거나 서버 오류(5xx)면 로그인을 그대로 둔다', () async {
    var refreshStatus = 0;
    final (:api, :session, :storage) = _signedIn(
      _expiringServer(
        refresh: (_) async {
          if (refreshStatus == 0) {
            throw http.ClientException('Connection reset');
          }
          return errorResponse(refreshStatus, 'INTERNAL');
        },
      ),
    );

    await expectLater(
      api.getJson('/users/me'),
      throwsA(isA<ApiNetworkException>()),
    );
    refreshStatus = 503;
    await expectLater(
      api.getJson('/users/me'),
      throwsA(
        isA<ApiException>().having((e) => e.statusCode, 'statusCode', 503),
      ),
    );

    expect(storage.tokens, isNotNull);
    expect(session.isSignedIn, isTrue);
    expect(session.sessionEnded, isFalse);
  });

  test('로그인 전에 받은 401 은 그대로 던지고 로그인 상태를 바꾸지 않는다', () async {
    final (:api, :session, storage: _) = _signedIn(
      (_) async => errorResponse(401, 'UNAUTHORIZED', '로그인이 필요해요.'),
      tokens: null,
    );
    var notified = 0;
    session.addListener(() => notified++);

    await expectLater(
      api.getJson('/users/me'),
      throwsA(
        isA<ApiException>()
            .having((e) => e is SessionExpiredException, 'session', isFalse)
            .having((e) => e.code, 'code', 'UNAUTHORIZED'),
      ),
    );
    expect(session.sessionEnded, isFalse);
    expect(notified, 0);
  });

  group('AuthSession', () {
    test('restore: 기기에 저장된 토큰을 읽는다', () async {
      final session = AuthSession(storage: MemoryTokenStorage(signedInTokens));
      addTearDown(session.dispose);

      expect(session.isSignedIn, isFalse);
      await session.restore();
      expect(session.isSignedIn, isTrue);
      expect(await session.accessToken(), 'access-1');
    });

    test('restore: 저장소를 읽지 못하면 로그인하지 않은 것으로 본다', () async {
      final session = AuthSession(storage: _BrokenTokenStorage());
      addTearDown(session.dispose);

      await session.restore();
      expect(session.isSignedIn, isFalse);
      expect(await session.accessToken(), isNull);
    });

    test('signIn 은 저장하고 알리며, signOut 은 지우고 sessionEnded 를 켠다', () async {
      final storage = MemoryTokenStorage();
      final session = AuthSession(storage: storage);
      addTearDown(session.dispose);
      var notified = 0;
      session.addListener(() => notified++);

      await session.signIn(signedInTokens);
      expect(storage.tokens, same(signedInTokens));
      expect(session.isSignedIn, isTrue);
      expect(session.sessionEnded, isFalse);

      await session.signOut();
      expect(storage.tokens, isNull);
      expect(session.isSignedIn, isFalse);
      expect(session.sessionEnded, isTrue);
      expect(notified, 2);

      // 다시 로그인하면 sessionEnded 가 꺼집니다.
      await session.signIn(signedInTokens);
      expect(session.sessionEnded, isFalse);
    });
  });
}

/// 읽으면 오류가 나는 저장소 (키 손상 등)
class _BrokenTokenStorage extends MemoryTokenStorage {
  @override
  Future<AuthTokens?> read() async => throw Exception('키스토어 오류');
}
