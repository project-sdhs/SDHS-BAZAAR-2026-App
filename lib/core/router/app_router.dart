import 'dart:async';

import 'package:flutter/foundation.dart';
// [뒤로 이동 추가] iOS 가장자리 스와이프를 지원하는 기본 페이지입니다.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/auth/auth_session.dart';
import '../../ui/pages/booth_detail/booth_detail_page.dart';
import '../../ui/pages/booths/booth_search_page.dart';
import '../../ui/pages/booths/booths_page.dart';
import '../../ui/pages/dev/button_catalog_page.dart';
import '../../ui/pages/dev/basic_catalog_page.dart';
import '../../ui/pages/dev/booth_view_catalog_page.dart';
import '../../ui/pages/dev/input_feedback_catalog_page.dart';
import '../../ui/pages/home/home_page.dart';
import '../../ui/pages/login/login_page.dart';
import '../../ui/pages/map/map_page.dart';
import '../../ui/pages/my/class/class_members_page.dart';
import '../../ui/pages/my/my_page.dart';
import '../../ui/pages/onboarding/onboarding_page.dart';
import '../../ui/pages/pay/booth_paused_page.dart';
import '../../ui/pages/pay/pay_page.dart';
import '../../ui/pages/pay/checkout_page.dart';
import '../../ui/pages/credit/credit_page.dart';
import '../../ui/pages/transactions/transactions_page.dart';
import '../../data/models/qr_pay.dart';
import '../../ui/pages/shell/main_shell.dart';
import 'routes.dart';

/// 앱의 모든 화면 경로를 등록하는 곳.
///
/// 새 화면을 만들면
/// 1. `routes.dart` 에 경로 상수를 추가하고
/// 2. 아래 `routes` 목록에 `GoRoute` 를 추가합니다.
///    하단 탭 안에 들어가는 화면이면 해당 탭의 `StatefulShellBranch` 안에 넣습니다.
///
/// [auth] 를 주면 로그인 상태에 따라 화면을 옮깁니다 ([_authRedirect]).
/// 테스트에서 로그인과 상관없는 화면만 볼 때는 넘기지 않아도 됩니다.
GoRouter createAppRouter({String? initialLocation, AuthSession? auth}) {
  return GoRouter(
    initialLocation: initialLocation ?? Routes.onboarding,
    refreshListenable: auth,
    redirect: auth == null
        ? null
        : (context, state) => _authRedirect(auth, state.uri.path),
    routes: [
      GoRoute(
        path: Routes.onboarding,
        pageBuilder: (context, state) => MaterialPage<void>(
          key: state.pageKey,
          child: const OnboardingPage(),
        ),
      ),
      GoRoute(
        path: Routes.login,
        // [뒤로 이동 수정] iOS에서 가장자리 스와이프를 지원
        pageBuilder: (context, state) =>
            MaterialPage<void>(key: state.pageKey, child: const LoginPage()),
      ),
      GoRoute(
        path: Routes.myClass,
        // TODO(auth): 로그인을 붙이면 `/users/me` 의 `class.id` 와 역할을 넘깁니다.
        builder: (context, state) =>
            const ClassMembersPage(classId: 8, canManageCashier: true),
      ),
      GoRoute(
        path: Routes.credit,
        builder: (context, state) => const CreditPage(),
      ),
      GoRoute(
        path: Routes.transactions,
        builder: (context, state) => const TransactionsPage(),
      ),
      GoRoute(
        path: Routes.checkout,
        redirect: (context, state) =>
            state.extra is QrPayInfo ? null : Routes.pay,
        builder: (context, state) =>
            CheckoutPage(info: state.extra! as QrPayInfo),
      ),
      GoRoute(
        path: Routes.payPaused,
        redirect: (context, state) =>
            state.extra is BoothPauseNotice ? null : Routes.pay,
        builder: (context, state) =>
            BoothPausedPage(notice: state.extra! as BoothPauseNotice),
      ),

      GoRoute(
        path: Routes.boothSearch,
        pageBuilder: (context, state) => MaterialPage<void>(
          key: state.pageKey,
          child: const BoothSearchPage(),
        ),
      ),

      // `/booths/search` 보다 뒤에 둬야 search 가 boothId 로 잡히지 않아요.
      GoRoute(
        path: Routes.boothDetailPattern,
        pageBuilder: (context, state) => MaterialPage<void>(
          key: state.pageKey,
          child: BoothDetailPage(boothId: state.pathParameters['boothId']!),
        ),
      ),

      // 하단 탭 5개. 탭마다 화면 기록(스택)을 따로 기억합니다.
      StatefulShellRoute.indexedStack(
        // [리뷰 2] 탭 첫 화면은 로그인으로 돌아가지 않으므로 별도 MaterialPage 감싸기를 제거
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.booths,
                builder: (context, state) => const BoothsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.pay,
                builder: (context, state) => const PayPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.map,
                builder: (context, state) => const MapPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.my,
                builder: (context, state) => const MyPage(),
              ),
            ],
          ),
        ],
      ),

      // 개발용 화면은 디버그 빌드에서만 등록합니다.
      if (kDebugMode)
        GoRoute(
          path: Routes.devBasics,
          builder: (context, state) => const BasicCatalogPage(),
        ),
      if (kDebugMode)
        GoRoute(
          path: Routes.devButtons,
          builder: (context, state) => const ButtonCatalogPage(),
        ),
      if (kDebugMode)
        GoRoute(
          path: Routes.devBoothView,
          builder: (context, state) => const BoothViewCatalogPage(),
        ),
      if (kDebugMode)
        GoRoute(
          path: Routes.devInputFeedback,
          builder: (context, state) => const InputFeedbackCatalogPage(),
        ),
    ],
  );
}

/// 로그인 상태에 따른 이동.
///
/// - 앱을 켜서 온보딩이 열릴 때 저장된 로그인이 있으면 바로 홈으로 갑니다.
/// - 로그인이 끝나면(갱신 거절 · 로그아웃) 로그인 화면으로 보냅니다.
///   로그인 전에 보는 화면(온보딩 · 로그인 · 개발용)은 그대로 둡니다.
///
/// 저장소를 읽어야 하는 온보딩만 기다리고, 나머지 이동은 바로 결정합니다.
FutureOr<String?> _authRedirect(AuthSession auth, String path) {
  if (path == Routes.onboarding) {
    return auth.restore().then((_) => auth.isSignedIn ? Routes.home : null);
  }
  final signedOutPage =
      path == Routes.login || path.startsWith(Routes.devPrefix);
  if (auth.sessionEnded && !signedOutPage) return Routes.login;
  return null;
}
