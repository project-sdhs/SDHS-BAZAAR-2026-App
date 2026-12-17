import 'package:bazaar_app/app_providers.dart';
import 'package:bazaar_app/core/router/app_router.dart';
import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/core/theme/app_theme.dart';
import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/auth/auth_session.dart';
import 'package:bazaar_app/data/auth/google_login.dart';
import 'package:bazaar_app/data/auth/token_storage.dart';
import 'package:bazaar_app/data/repositories/auth_repository.dart';
import 'package:bazaar_app/ui/pages/home/home_page.dart';
import 'package:bazaar_app/ui/pages/login/login_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../support/auth_fixtures.dart';

/// 로그인 화면부터 실제 라우터로 띄웁니다. Google 은 [google], 서버는 [server] 가 대신합니다.
Future<MemoryTokenStorage> _pumpLogin(
  WidgetTester tester, {
  required GoogleLogin google,
  required Future<http.Response> Function(http.Request request) server,
}) async {
  final client = MockClient(server);
  final storage = MemoryTokenStorage();
  final session = AuthSession(
    storage: storage,
    api: ApiClient(baseUrl: 'http://test', httpClient: client),
  );
  addTearDown(session.dispose);
  final router = createAppRouter(initialLocation: Routes.login, auth: session);
  addTearDown(router.dispose);

  await tester.pumpWidget(
    AppProviders(
      authSession: session,
      authRepository: AuthRepository(
        ApiClient(baseUrl: 'http://test', httpClient: client, auth: session),
        session,
      ),
      googleLogin: google,
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return storage;
}

Future<http.Response> _noServer(http.Request request) =>
    throw StateError('서버를 부르면 안 돼요: ${request.url}');

final _googleButton = find.text('Google 계정으로 로그인');

void main() {
  testWidgets('Google 로그인 버튼과 학교 계정 안내가 있고, 카카오 · Apple 버튼은 없다', (
    tester,
  ) async {
    await _pumpLogin(tester, google: FakeGoogleLogin(), server: _noServer);

    expect(_googleButton, findsOneWidget);
    expect(find.text(LoginPage.schoolAccountNotice), findsOneWidget);
    expect(find.textContaining('카카오'), findsNothing);
    expect(find.textContaining('Apple'), findsNothing);
  });

  testWidgets('Google 로그인에 성공하면 토큰을 저장하고 홈으로 간다 (뒤로 가도 로그인으로 안 돌아옴)', (
    tester,
  ) async {
    final google = FakeGoogleLogin();
    final storage = await _pumpLogin(
      tester,
      google: google,
      server: (request) async {
        expect(request.url.path, '/auth/social');
        return jsonResponse(socialLoginJson());
      },
    );

    await tester.tap(_googleButton);
    await tester.pumpAndSettle();

    expect(google.calls, 1);
    expect(storage.tokens!.refreshToken, 'refresh-1');
    expect(find.byType(HomePage), findsOneWidget);
    final context = tester.element(find.byType(HomePage));
    expect(GoRouter.of(context).state.uri.path, Routes.home);
    expect(GoRouter.of(context).canPop(), isFalse);
    expect(find.byType(LoginPage, skipOffstage: false), findsNothing);
  });

  testWidgets('계정 선택 창을 닫으면 서버를 부르지 않고 로그인 화면에 남는다', (tester) async {
    final storage = await _pumpLogin(
      tester,
      google: FakeGoogleLogin(idTokenValue: null),
      server: _noServer,
    );

    await tester.tap(_googleButton);
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(storage.tokens, isNull);
  });

  testWidgets('서버가 Google 토큰을 거절하면 서버 메시지를 보여 주고 로그인 화면에 남는다', (tester) async {
    final storage = await _pumpLogin(
      tester,
      google: FakeGoogleLogin(),
      server: (_) async => errorResponse(
        401,
        'UNAUTHORIZED',
        '소셜 로그인 정보를 확인하지 못했어요. 다시 로그인해 주세요.',
      ),
    );

    await tester.tap(_googleButton);
    await tester.pumpAndSettle();

    expect(find.text('소셜 로그인 정보를 확인하지 못했어요. 다시 로그인해 주세요.'), findsOneWidget);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(storage.tokens, isNull);
  });

  testWidgets('Google 로그인이 실패하면 다시 시도하라고 알린다', (tester) async {
    await _pumpLogin(
      tester,
      google: FakeGoogleLogin(error: const GoogleLoginException()),
      server: _noServer,
    );

    await tester.tap(_googleButton);
    await tester.pumpAndSettle();

    expect(find.text('Google 로그인에 실패했어요. 잠시 뒤 다시 시도해 주세요.'), findsOneWidget);
    expect(find.byType(LoginPage), findsOneWidget);
  });
}
