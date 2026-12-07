import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/ui/pages/booths/widgets/booth_list_header.dart';
import 'package:bazaar_app/ui/pages/home/home_search_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('홈 검색바의 바깥 여백을 확인한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Column(children: [HomeSearchBar()])),
      ),
    );
    final bar = tester.getRect(find.byType(HomeSearchBar));
    final entry = tester.getRect(find.byType(BoothSearchEntry));

    expect(entry.left - bar.left, 16);
    expect(bar.right - entry.right, 16);
    expect(bar.bottom - entry.bottom, 28);
  });

  testWidgets('검색바를 누르면 검색 화면으로 이동하고 돌아온다', (tester) async {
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
    await tester.tap(find.text(BoothSearchEntry.hintText));
    await tester.pumpAndSettle();
    expect(
      GoRouterState.of(tester.element(find.text('검색 화면'))).uri.path,
      Routes.boothSearch,
    );
    expect(router.canPop(), isTrue);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(HomeSearchBar), findsOneWidget);
  });
}
