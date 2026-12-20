import 'dart:async';

import 'package:bazaar_app/data/models/booth.dart';
import 'package:bazaar_app/data/models/popular_booth.dart';
import 'package:bazaar_app/data/repositories/booth_repository.dart';
import 'package:bazaar_app/ui/pages/home/home_busy_booths_section.dart';
import 'package:bazaar_app/ui/pages/home/home_intro.dart';
import 'package:bazaar_app/ui/pages/home/home_page.dart';
import 'package:bazaar_app/ui/pages/home/home_special_booth_section.dart';
import 'package:bazaar_app/ui/pages/home/home_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../../support/fake_booth_repository.dart';

const detail = Booth(
  id: 7,
  name: '서버 부스',
  category: '분식',
  type: BoothType.normal,
  status: BoothStatus.open,
  menuCount: 3,
  minPrice: 1500,
);
const special = Booth(
  id: 101,
  name: '서버 특별 부스',
  category: '굿즈',
  type: BoothType.special,
  status: BoothStatus.open,
  menuCount: 9,
  minPrice: 2000,
);
PopularBoothsResult popular(int minute) => PopularBoothsResult(
  baseTime: DateTime.utc(2026, 12, 19, 3, minute),
  items: const [
    PopularBooth(rank: 1, boothId: 7, name: '서버 부스', paymentCount: 8),
  ],
);

Future<void> mount(
  WidgetTester tester,
  BoothRepository repository, {
  double scale = 1,
}) async {
  await tester.pumpWidget(
    Provider<BoothRepository>.value(
      value: repository,
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const HomePage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('빈 목록은 오류와 구분하고 짧은 홈에서도 당겨서 전체 응답을 갱신한다', (tester) async {
    var count = 0, details = 0, featured = 0, rankings = 0;
    final repo = FakeBoothRepository(
      openCount: () async {
        count++;
        return count == 1 ? 0 : 12;
      },
      booths: (_, _) async {
        details++;
        return [detail];
      },
      featured: () async {
        featured++;
        return featured == 1 ? [] : [special];
      },
      popularResponse: () async {
        rankings++;
        return rankings == 1
            ? PopularBoothsResult(baseTime: DateTime.utc(2026), items: [])
            : popular(40);
      },
    );
    addTearDown(repo.close);
    await mount(tester, repo);
    expect(find.text('오늘 열린 부스 0곳'), findsOneWidget);
    expect(find.text('아직 표시할 부스가 없어요'), findsOneWidget);
    expect(find.text('아직 등록된 특별 부스가 없어요'), findsOneWidget);
    expect(find.text('다시 시도'), findsNothing);
    final logoPosition = tester.getTopLeft(find.byType(HomeTopBar));
    await tester.drag(find.byType(ListView), const Offset(0, 350));
    await tester.pumpAndSettle();
    expect([count, details, featured, rankings], [2, 2, 2, 2]);
    expect(find.text('오늘 열린 부스 12곳'), findsOneWidget);
    expect(find.text('12:40 기준'), findsOneWidget);
    final section = tester.widget<HomeSpecialBoothsSection>(
      find.byType(HomeSpecialBoothsSection),
    );
    expect(section.booths.single.boothId, 101);
    expect(tester.getTopLeft(find.byType(HomeTopBar)), logoPosition);
  });

  testWidgets('모든 조회 오류에 재시도를 제공하고 버튼으로 홈을 복구한다', (tester) async {
    var count = 0;
    var fail = true;
    final repo = FakeBoothRepository(
      openCount: () async {
        count++;
        if (fail) throw Exception('오프라인');
        return 2;
      },
      booths: (_, _) async {
        if (fail) throw Exception('오프라인');
        return [detail];
      },
      featured: () async {
        if (fail) throw Exception('오프라인');
        return [special];
      },
      popularResponse: () async {
        if (fail) throw Exception('오프라인');
        return popular(41);
      },
    );
    addTearDown(repo.close);
    await mount(tester, repo);
    for (final type in [
      HomeIntro,
      HomeBusyBoothsSection,
      HomeSpecialBoothsSection,
    ]) {
      expect(
        find.descendant(of: find.byType(type), matching: find.text('다시 시도')),
        findsOneWidget,
      );
    }
    fail = false;
    await tester.tap(
      find.descendant(of: find.byType(HomeIntro), matching: find.text('다시 시도')),
    );
    await tester.pumpAndSettle();
    expect(count, 2);
    expect(find.text('오늘 열린 부스 2곳'), findsOneWidget);
    expect(find.text('다시 시도'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('인기 부스만 실패해도 나머지를 표시하며 해당 오류 버튼으로 복구한다', (tester) async {
    var attempts = 0;
    final repo = FakeBoothRepository(
      openCount: () async => 2,
      booths: (_, _) async => [detail],
      featured: () async => [special],
      popularResponse: () async {
        attempts++;
        if (attempts == 1) throw Exception('오프라인');
        return popular(42);
      },
    );
    addTearDown(repo.close);
    await mount(tester, repo);
    expect(find.text('오늘 열린 부스 2곳'), findsOneWidget);
    final section = tester.widget<HomeSpecialBoothsSection>(
      find.byType(HomeSpecialBoothsSection),
    );
    expect(section.booths.single.boothId, 101);
    final retry = find.descendant(
      of: find.byType(HomeBusyBoothsSection),
      matching: find.text('다시 시도'),
    );
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('12:42 기준'), findsOneWidget);
    expect(find.text('인기 부스를 불러오지 못했어요'), findsNothing);
  });

  testWidgets('겹친 새로고침은 하나의 요청 묶음을 공유하고 모두 끝날 때 완료된다', (tester) async {
    var count = 0, details = 0, featured = 0, rankings = 0;
    final countResponse = Completer<int>();
    final featuredResponse = Completer<List<Booth>>();
    final rankingResponse = Completer<PopularBoothsResult>();
    final repo = FakeBoothRepository(
      openCount: () async {
        count++;
        return count == 1 ? 0 : countResponse.future;
      },
      booths: (_, _) async {
        details++;
        return [detail];
      },
      featured: () async {
        featured++;
        return featured == 1 ? [] : featuredResponse.future;
      },
      popularResponse: () async {
        rankings++;
        return rankings == 1 ? popular(1) : rankingResponse.future;
      },
    );
    addTearDown(repo.close);
    await mount(tester, repo);
    final refresh = tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh;
    final first = refresh();
    final second = refresh();
    expect(identical(first, second), isTrue);
    expect([count, details, featured, rankings], [2, 2, 2, 2]);
    var finished = false;
    first.then((_) => finished = true);
    countResponse.complete(1);
    rankingResponse.complete(popular(43));
    await tester.pump();
    expect(finished, isFalse);
    featuredResponse.complete([special]);
    await first;
    await tester.pumpAndSettle();
    expect(finished, isTrue);
    expect(find.text('12:43 기준'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('좁은 화면과 큰 글자에서 빈 상태·오류 안내가 넘치지 않는다', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = FakeBoothRepository(
      openCount: () async => 0,
      popularResponse: () async => throw Exception('오프라인'),
    );
    addTearDown(repo.close);
    await mount(tester, repo, scale: 2);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
