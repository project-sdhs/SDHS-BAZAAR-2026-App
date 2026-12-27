import 'package:flutter/foundation.dart';
// [뒤로 이동 추가] iOS 가장자리 스와이프를 지원하는 기본 페이지입니다.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../ui/pages/booth_detail/booth_detail_page.dart';
import '../../ui/pages/booths/booth_search_page.dart';
import '../../ui/pages/booths/booths_page.dart';
import '../../ui/pages/booths/my/booth_payments_page.dart';
import '../../ui/pages/booths/my/booth_operation_page.dart';
import '../../ui/pages/booths/my/booth_live_scope.dart';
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
GoRouter createAppRouter({String? initialLocation}) {
  final liveObserver = RouteObserver<PageRoute<dynamic>>();
  return GoRouter(
    initialLocation: initialLocation ?? Routes.onboarding,
    observers: [liveObserver],
    routes: [
      GoRoute(
        path: Routes.boothPaymentsPattern,
        redirect: (context, state) {
          final id = int.tryParse(state.pathParameters['boothId'] ?? '');
          return id == null || id <= 0 ? Routes.my : null;
        },
        pageBuilder: (context, state) => MaterialPage<void>(
          key: state.pageKey,
          child: BoothLiveScope(
            boothId: int.parse(state.pathParameters['boothId']!),
            observer: liveObserver,
            child: BoothPaymentsPage(
              boothId: int.parse(state.pathParameters['boothId']!),
              boothName: state.extra is String ? state.extra! as String : null,
            ),
          ),
        ),
      ),
      GoRoute(
        path: Routes.boothOperationPattern,
        redirect: (context, state) {
          final id = int.tryParse(state.pathParameters['boothId'] ?? '');
          return id == null || id <= 0 ? Routes.my : null;
        },
        pageBuilder: (context, state) => MaterialPage<void>(
          key: state.pageKey,
          child: BoothLiveScope(
            boothId: int.parse(state.pathParameters['boothId']!),
            observer: liveObserver,
            child: BoothOperationPage(
              boothId: int.parse(state.pathParameters['boothId']!),
              boothName: state.extra is String ? state.extra! as String : null,
            ),
          ),
        ),
      ),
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
