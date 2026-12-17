import 'package:bazaar_app/app.dart';
import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/data/auth/auth_session.dart';
import 'package:bazaar_app/data/auth/token_storage.dart';
import 'package:bazaar_app/ui/components/buttons/buttons.dart';
import 'package:bazaar_app/ui/pages/home/home_page.dart';
import 'package:bazaar_app/ui/pages/login/login_page.dart';
import 'package:bazaar_app/ui/pages/onboarding/onboarding_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/auth_fixtures.dart';

String _location(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Navigator).first)).state.uri.path;

/// [storage] 에 저장된 로그인으로 앱을 켭니다.
Future<AuthSession> _startApp(
  WidgetTester tester,
  MemoryTokenStorage storage, {
  String? initialLocation,
}) async {
  final session = AuthSession(storage: storage);
  addTearDown(session.dispose);
  await tester.pumpWidget(
    BazaarApp(authSession: session, initialLocation: initialLocation),
  );
  await tester.pumpAndSettle();
  return session;
}

void main() {
  testWidgets('저장된 로그인이 없으면 온보딩에서 시작한다', (tester) async {
    await _startApp(tester, MemoryTokenStorage());

    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(_location(tester), Routes.onboarding);
  });

  testWidgets('저장된 로그인이 있으면 온보딩을 건너뛰고 홈에서 시작한다', (tester) async {
    await _startApp(tester, MemoryTokenStorage(signedInTokens));

    expect(find.byType(HomePage), findsOneWidget);
    expect(_location(tester), Routes.home);
    final context = tester.element(find.byType(HomePage));
    expect(GoRouter.of(context).canPop(), isFalse);
  });

  testWidgets('로그인이 끝나면(갱신 거절 · 로그아웃) 로그인 화면으로 간다', (tester) async {
    final storage = MemoryTokenStorage(signedInTokens);
    final session = await _startApp(
      tester,
      storage,
      initialLocation: Routes.booths,
    );
    expect(_location(tester), Routes.booths);

    // ApiClient 가 갱신을 거절당했을 때와 같은 신호입니다.
    await session.signOut();
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(_location(tester), Routes.login);
    expect(storage.tokens, isNull);
  });

  testWidgets('마이 → 로그아웃 → 확인하면 토큰을 지우고 로그인 화면으로 간다', (tester) async {
    final storage = MemoryTokenStorage(signedInTokens);
    await _startApp(tester, storage, initialLocation: Routes.my);

    final row = find.text('로그아웃');
    await tester.scrollUntilVisible(row, 200);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('로그아웃할까요?'), findsOneWidget);

    await tester.tap(find.widgetWithText(AppButton, '로그아웃'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(_location(tester), Routes.login);
    expect(storage.tokens, isNull);
  });
}
