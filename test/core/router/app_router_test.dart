import 'package:bazaar_app/app.dart';
import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/ui/components/booth_view/booth_views.dart';
import 'package:bazaar_app/ui/pages/booths/booths_page.dart';
import 'package:bazaar_app/ui/pages/dev/button_catalog_page.dart';
import 'package:bazaar_app/ui/pages/dev/input_feedback_catalog_page.dart';
import 'package:bazaar_app/ui/pages/home/home_page.dart';
import 'package:bazaar_app/ui/pages/login/login_page.dart';
import 'package:bazaar_app/ui/pages/onboarding/onboarding_page.dart';
import 'package:bazaar_app/ui/pages/shell/main_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

// 지금 라우터가 가리키는 경로
String _location(WidgetTester tester) {
  final context = tester.element(find.byType(Navigator).first);
  // [뒤로 이동 수정] push로 추가된 최상단 화면의 경로를 확인합니다.
  return GoRouter.of(context).state.uri.path;
}

/// 하단 탭 바 (MainShell 의 `Key('bottomTabBar')`)
final _tabBar = find.byKey(const Key('bottomTabBar'));

void main() {
  testWidgets('앱은 온보딩에서 시작한다', (tester) async {
    await tester.pumpWidget(const BazaarApp());
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(_location(tester), Routes.onboarding);
  });

  testWidgets('시작하기를 누르면 로그인으로 간다', (tester) async {
    await tester.pumpWidget(const BazaarApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(_location(tester), Routes.login);
  });

  testWidgets('건너뛰기를 눌러도 로그인으로 간다', (tester) async {
    await tester.pumpWidget(const BazaarApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('건너뛰기'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(_location(tester), Routes.login);
  });

  testWidgets('로그인의 "로그인 없이 홈으로 (개발용)" → 하단 탭 5개가 있는 홈', (tester) async {
    await tester.pumpWidget(const BazaarApp(initialLocation: Routes.login));
    await tester.pumpAndSettle();

    await tester.tap(find.text('로그인 없이 홈으로 (개발용)'));
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(MainShell), findsOneWidget);
    expect(_location(tester), Routes.home);

    expect(_tabBar, findsOneWidget);
    for (final label in ['홈', '부스', 'QR 결제', '지도', '마이']) {
      expect(
        find.descendant(of: _tabBar, matching: find.text(label)),
        findsOneWidget,
      );
    }
  });

  testWidgets('탭을 누르면 해당 탭 화면으로 바뀐다', (tester) async {
    await tester.pumpWidget(const BazaarApp(initialLocation: Routes.home));
    await tester.pumpAndSettle();

    final tabs = {
      '부스': Routes.booths,
      'QR 결제': Routes.pay,
      '지도': Routes.map,
      '마이': Routes.my,
      '홈': Routes.home,
    };
    for (final MapEntry(key: label, value: path) in tabs.entries) {
      await tester.tap(
        find.descendant(of: _tabBar, matching: find.text(label)),
      );
      await tester.pumpAndSettle();
      expect(_location(tester), path, reason: '$label 탭');
    }
    expect(find.byType(BoothsPage, skipOffstage: false), findsOneWidget);
  });

  testWidgets('스크린리더는 탭을 버튼으로 읽고 선택된 탭을 알 수 있다', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const BazaarApp(initialLocation: Routes.home));
    await tester.pumpAndSettle();

    for (final label in ['홈', '부스', 'QR 결제', '지도', '마이']) {
      expect(
        find.descendant(of: _tabBar, matching: find.bySemanticsLabel(label)),
        findsOneWidget,
        reason: '$label 은 한 번만 읽혀야 한다',
      );
    }

    expect(
      tester.getSemantics(
        find.descendant(of: _tabBar, matching: find.bySemanticsLabel('홈')),
      ),
      matchesSemantics(
        label: '홈',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(
        find.descendant(of: _tabBar, matching: find.bySemanticsLabel('QR 결제')),
      ),
      matchesSemantics(
        label: 'QR 결제',
        isButton: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('디버그 빌드에서는 /dev/input-feedback 카탈로그가 열린다', (tester) async {
    await tester.pumpWidget(
      const BazaarApp(initialLocation: Routes.devInputFeedback),
    );
    await tester.pumpAndSettle();

    expect(find.byType(InputFeedbackCatalogPage), findsOneWidget);
  });

  testWidgets('디버그 빌드에서는 /dev/booth-view 카탈로그가 열린다', (tester) async {
    await tester.pumpWidget(
      const BazaarApp(initialLocation: Routes.devBoothView),
    );
    await tester.pumpAndSettle();

    expect(find.text('부스 카드 카탈로그'), findsOneWidget);
    expect(find.byType(BoothView), findsWidgets);
  });

  testWidgets('디버그 빌드에서 버튼 카탈로그 경로가 열린다', (tester) async {
    await tester.pumpWidget(
      const BazaarApp(initialLocation: Routes.devButtons),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ButtonCatalogPage), findsOneWidget);
  });

  testWidgets('로그인 화면에서 두 개발 카탈로그에 모두 들어갈 수 있다', (tester) async {
    await tester.pumpWidget(const BazaarApp(initialLocation: Routes.login));
    await tester.pumpAndSettle();

    expect(find.text('버튼 카탈로그 (개발용)'), findsOneWidget);
    expect(find.text('입력 · 피드백 카탈로그 (개발용)'), findsOneWidget);

    await tester.tap(find.text('버튼 카탈로그 (개발용)'));
    await tester.pumpAndSettle();

    expect(find.byType(ButtonCatalogPage), findsOneWidget);
  });
}
