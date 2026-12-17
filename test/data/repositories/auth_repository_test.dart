import 'dart:convert';

import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/auth/auth_session.dart';
import 'package:bazaar_app/data/auth/token_storage.dart';
import 'package:bazaar_app/data/models/auth_tokens.dart';
import 'package:bazaar_app/data/repositories/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/auth_fixtures.dart';

typedef _Repo = ({
  AuthRepository repository,
  AuthSession session,
  MemoryTokenStorage storage,
});

/// 서버 대신 [server] 를 부르는 저장소. [tokens] 가 있으면 로그인된 상태로 시작합니다.
_Repo _repo(
  Future<http.Response> Function(http.Request request) server, {
  AuthTokens? tokens,
  String? platform = 'ios',
}) {
  final client = MockClient(server);
  final storage = MemoryTokenStorage(tokens);
  final session = AuthSession(
    storage: storage,
    api: ApiClient(baseUrl: 'http://test', httpClient: client),
  );
  addTearDown(session.dispose);
  final repository = AuthRepository(
    ApiClient(baseUrl: 'http://test', httpClient: client, auth: session),
    session,
    platform: platform,
  );
  return (repository: repository, session: session, storage: storage);
}

void main() {
  test('Google 로그인: ID 토큰을 POST /auth/social 로 보내고 받은 토큰을 저장한다', () async {
    final (:repository, :session, :storage) = _repo((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/auth/social');
      expect(request.headers['Authorization'], isNull);
      expect(jsonDecode(request.body), {
        'provider': 'google',
        'token': 'google-id-token',
        'platform': 'ios',
      });
      return jsonResponse(socialLoginJson(isNewUser: true));
    });

    final result = await repository.signInWithGoogle('google-id-token');

    expect(result.isNewUser, isTrue);
    expect(result.user.name, '이재원');
    expect(storage.tokens!.accessToken, 'access-1');
    expect(storage.tokens!.refreshToken, 'refresh-1');
    expect(session.isSignedIn, isTrue);
  });

  test('Google 로그인: platform 을 안 넘기면 지금 기기 종류를 보낸다', () async {
    // flutter_test 의 기본 기기는 Android 입니다.
    final (:repository, session: _, storage: _) = _repo((request) async {
      expect((jsonDecode(request.body) as Map)['platform'], 'android');
      return jsonResponse(socialLoginJson());
    }, platform: null);

    await repository.signInWithGoogle('google-id-token');
  });

  test('Google 로그인: 서버가 토큰을 확인하지 못하면 401 을 던지고 저장하지 않는다', () async {
    final (:repository, :session, :storage) = _repo(
      (_) async => errorResponse(
        401,
        'UNAUTHORIZED',
        '소셜 로그인 정보를 확인하지 못했어요. 다시 로그인해 주세요.',
      ),
    );

    await expectLater(
      repository.signInWithGoogle('bad-token'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 401)
            .having((e) => e is SessionExpiredException, 'session', isFalse),
      ),
    );
    expect(storage.tokens, isNull);
    expect(session.isSignedIn, isFalse);
  });

  test('로그아웃: Refresh 토큰을 폐기하고 기기의 토큰을 지운다', () async {
    final (:repository, :session, :storage) = _repo((request) async {
      expect(request.url.path, '/auth/logout');
      expect(request.headers['Authorization'], 'Bearer access-1');
      expect(jsonDecode(request.body), {'refreshToken': 'refresh-1'});
      return http.Response('', 204);
    }, tokens: signedInTokens);

    await repository.logout();

    expect(storage.tokens, isNull);
    expect(session.sessionEnded, isTrue);
  });

  test('로그아웃: 보내는 사이 토큰이 갱신됐으면 새 Refresh 토큰도 폐기한다', () async {
    final revoked = <Object?>[];
    final (:repository, session: _, :storage) = _repo((request) async {
      if (request.url.path == '/auth/refresh') {
        return jsonResponse(tokenJson('access-2', 'refresh-2'));
      }
      if (request.headers['Authorization'] != 'Bearer access-2') {
        return errorResponse(401, 'TOKEN_EXPIRED');
      }
      revoked.add(jsonDecode(request.body));
      return http.Response('', 204);
    }, tokens: signedInTokens);

    await repository.logout();

    expect(revoked, [
      {'refreshToken': 'refresh-1'},
      {'refreshToken': 'refresh-2'},
    ]);
    expect(storage.tokens, isNull);
  });

  test('로그아웃: 서버에 닿지 못해도 기기에서는 로그아웃한다', () async {
    final (:repository, :session, :storage) = _repo(
      (_) async => throw http.ClientException('Connection reset'),
      tokens: signedInTokens,
    );

    await repository.logout();

    expect(storage.tokens, isNull);
    expect(session.isSignedIn, isFalse);
  });

  test('내 정보: GET /users/me', () async {
    final (:repository, session: _, storage: _) = _repo((request) async {
      expect(request.url.path, '/users/me');
      expect(request.headers['Authorization'], 'Bearer access-1');
      return jsonResponse(socialLoginJson()['user']);
    }, tokens: signedInTokens);

    expect((await repository.me()).studentNo, '2205');
  });
}
