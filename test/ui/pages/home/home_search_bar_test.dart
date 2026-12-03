import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/core/theme/app_colors.dart';
import 'package:bazaar_app/ui/pages/home/home_search_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('390 너비에서 검색바 여백과 아이콘·문구 위치가 맞는다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Column(children: [HomeSearchBar()])),
      ),
    );
    final surface = find.descendant(
      of: find.byType(HomeSearchBar),
      matching: find.byType(Material),
    );
    final rect = tester.getRect(surface);
    expect(rect.left, 16);
    expect(rect.width, 358);
    expect(rect.height, 56);
    expect(tester.widget<Material>(surface).color, AppColors.surface);
    final icon = tester.getRect(find.byIcon(Icons.search_rounded));
    expect(icon.left - rect.left, 16);
    expect(icon.top - rect.top, 16);
    expect(rect.right - icon.right, 318);
    expect(tester.getRect(find.text('반·부스·메뉴 검색')).left - rect.left, 48);
    expect(tester.getRect(find.byType(HomeSearchBar)).bottom - rect.bottom, 28);
  });

  testWidgets('검색바를 누르면 검색 경로를 push하고 이전 화면으로 돌아온다', (tester) async {
    final router = GoRouter(
      initialLocation: Routes.home,
      routes: [
        GoRoute(
          path: Routes.home,
          builder: (_, state) => const Scaffold(body: HomeSearchBar()),
        ),
        GoRoute(
          path: Routes.boothSearch,
          builder: (_, state) => const Scaffold(body: Text('검색 화면')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('반·부스·메뉴 검색'));
    await tester.pumpAndSettle();
    expect(
      GoRouterState.of(tester.element(find.text('검색 화면'))).uri.path,
      Routes.boothSearch,
    );
    expect(find.text('검색 화면'), findsOneWidget);
    expect(router.canPop(), isTrue);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(HomeSearchBar), findsOneWidget);
  });
}
