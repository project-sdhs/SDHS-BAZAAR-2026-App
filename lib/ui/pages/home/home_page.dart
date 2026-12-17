import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/models/booth.dart';
import '../../../data/models/popular_booth.dart';
import '../../../data/repositories/booth_repository.dart';
import 'home_busy_booths_section.dart';
import 'home_intro.dart';
import 'home_search_bar.dart';
import 'home_special_booth_section.dart';
import 'home_top_bar.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<int> _openBoothCount;
  late Future<_BusyBoothsData> _busyBooths;
  late Future<List<HomeSpecialBoothItem>> _specialBooths;

  @override
  void initState() {
    super.initState();
    final repository = context.read<BoothRepository>();
    _openBoothCount = repository.openBoothCount();
    final booths = repository.booths();
    _specialBooths = _loadSpecialBooths(repository, booths);
    _busyBooths = _loadBusyBooths(repository, booths);
  }

  Future<List<HomeSpecialBoothItem>> _loadSpecialBooths(
    BoothRepository repository,
    Future<List<Booth>> request,
  ) async {
    final booths = await request;

    return [
      for (final booth in booths)
        if (booth.type == BoothType.special)
          HomeSpecialBoothItem(
            boothId: booth.id,
            name: booth.name,
            category: booth.category,
            locationLabel: booth.locationLabel,
            minPrice: booth.minPrice,
            menuCount: booth.menuCount,
            thumbnail: switch (repository.imageUrl(booth.imageUrl)) {
              final String url => NetworkImage(url),
              null => null,
            },
          ),
    ];
  }

  Future<_BusyBoothsData> _loadBusyBooths(
    BoothRepository repository,
    Future<List<Booth>> booths,
  ) async {
    // 인기 순위·주문 수·baseTime은 같은 응답에서 받고, 카드의 보충 정보는 ID로 연결합니다.
    final responses = await Future.wait<Object>([
      repository.popularBooths(),
      booths,
    ]);
    final popular = responses[0] as PopularBoothsResult;
    final details = {
      for (final booth in responses[1] as List<Booth>) booth.id: booth,
    };
    return _BusyBoothsData(
      baseTime: popular.baseTime,
      booths: [
        for (final item in popular.items)
          HomeBusyBoothItem(
            boothId: item.boothId,
            rank: item.rank,
            name: item.name,
            category: details[item.boothId]?.category ?? '분류 미정',
            paymentCount: item.paymentCount,
            locationLabel: details[item.boothId]?.locationLabel,
            minPrice: details[item.boothId]?.minPrice,
            thumbnail: switch (repository.imageUrl(
              details[item.boothId]?.imageUrl,
            )) {
              final String url => NetworkImage(url),
              null => null,
            },
          ),
      ],
    );
  }

  Future<void> _refresh() async {
    final repository = context.read<BoothRepository>();
    final openBoothCount = repository.openBoothCount();
    final booths = repository.booths();
    final specialBooths = _loadSpecialBooths(repository, booths);
    final busyBooths = _loadBusyBooths(repository, booths);

    setState(() {
      _openBoothCount = openBoothCount;
      _specialBooths = specialBooths;
      _busyBooths = busyBooths;
    });

    try {
      await Future.wait<Object>([openBoothCount, specialBooths, busyBooths]);
    } catch (_) {
      // 각 위젯에서 요청 오류를 표시합니다.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            HomeTopBar(
              hasUnread: true,
              onNotificationPressed: () {
                // 알림 화면 연결은 별도 작업입니다.
              },
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    HomeIntro(openBoothCount: _openBoothCount),
                    const HomeSearchBar(),
                    FutureBuilder<_BusyBoothsData>(
                      future: _busyBooths,
                      builder: (context, snapshot) {
                        final done =
                            snapshot.connectionState == ConnectionState.done;
                        final data = done && !snapshot.hasError
                            ? snapshot.data
                            : null;
                        return HomeBusyBoothsSection(
                          booths: data?.booths ?? const [],
                          referenceTime: data != null && data.booths.isNotEmpty
                              ? data.baseTime
                              : null,
                          statusMessage: !done
                              ? '인기 부스를 불러오는 중이에요'
                              : snapshot.hasError
                              ? '인기 부스를 불러오지 못했어요'
                              : null,
                        );
                      },
                    ),
                    const SizedBox(height: 28),
                    FutureBuilder<List<HomeSpecialBoothItem>>(
                      future: _specialBooths,
                      builder: (context, snapshot) {
                        final loading =
                            snapshot.connectionState != ConnectionState.done;
                        final failed = !loading && snapshot.hasError;
                        return HomeSpecialBoothsSection(
                          booths: !loading && !failed
                              ? snapshot.data ?? const <HomeSpecialBoothItem>[]
                              : const [],
                          statusMessage: loading
                              ? '특별 부스를 불러오는 중이에요'
                              : failed
                              ? '특별 부스를 불러오지 못했어요'
                              : null,
                          onRetry: failed ? _refresh : null,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BusyBoothsData {
  const _BusyBoothsData({required this.baseTime, required this.booths});

  final DateTime baseTime;
  final List<HomeBusyBoothItem> booths;
}
