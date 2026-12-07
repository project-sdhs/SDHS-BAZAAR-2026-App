import 'package:bazaar_app/app_providers.dart';
import 'package:bazaar_app/core/router/app_router.dart';
import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/ui/pages/booths/booth_search_page.dart';
import 'package:bazaar_app/ui/pages/home/home_search_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_booth_repository.dart';

void main() {
  testWidgets(
    '홈 검색바에서 검색 화면으로 가로 슬라이드하고 뒤로 돌아온다',
    (tester) async {
      final router = createAppRouter(initialLocation: Routes.home);
      final repository = FakeBoothRepository();
      addTearDown(router.dispose);
      addTearDown(repository.close);
      await tester.pumpWidget(
        AppProviders(
          boothRepository: repository,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(HomeSearchBar),
          matching: find.text('반 · 부스 · 메뉴 검색'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final duringPush = tester.getTopLeft(find.byType(BoothSearchPage)).dx;
      expect(duringPush, greaterThan(0));
      expect(
        duringPush,
        lessThan(tester.view.physicalSize.width / tester.view.devicePixelRatio),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byType(BoothSearchPage)).dx,
        closeTo(0, 0.01),
      );
      router.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.getTopLeft(find.byType(BoothSearchPage)).dx,
        greaterThan(0),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BoothSearchPage), findsNothing);
      expect(find.byType(HomeSearchBar), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}
