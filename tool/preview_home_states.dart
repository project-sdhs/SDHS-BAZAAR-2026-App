import 'package:flutter/material.dart';

import 'package:bazaar_app/app_providers.dart';
import 'package:bazaar_app/core/router/app_router.dart';
import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/core/theme/app_theme.dart';
import 'package:bazaar_app/data/models/booth.dart';
import 'package:bazaar_app/data/models/popular_booth.dart';

import 'preview_home_special_booths.dart' as examples;

/// 미리보기 전용: 첫 응답만 빈 목록 또는 오류로 만들고 재요청은 예시로 성공합니다.
/// 실제 서버에는 요청하지 않습니다. lib/main.dart에는 연결하지 않습니다.
class PreviewHomeStatesRepository
    extends examples.PreviewSpecialBoothRepository {
  PreviewHomeStatesRepository({required this.mode});

  final String mode;
  final Map<String, int> _requests = {};

  Future<T> _load<T>(String key, Future<T> Function() success, T empty) async {
    final attempt = _requests.update(
      key,
      (value) => value + 1,
      ifAbsent: () => 1,
    );
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (attempt == 1) {
      if (mode == 'error') throw StateError('미리보기용 네트워크 오류');
      if (mode == 'empty') return empty;
    }
    return success();
  }

  @override
  Future<int> openBoothCount() => _load('count', super.openBoothCount, 0);

  @override
  Future<List<Booth>> booths({String sort = 'grade', String? query}) => _load(
    'booths',
    () => super.booths(sort: sort, query: query),
    const <Booth>[],
  );

  @override
  Future<List<Booth>> featuredBooths() =>
      _load('featured', super.featuredBooths, const <Booth>[]);

  @override
  Future<PopularBoothsResult> popularBooths() => _load(
    'popular',
    super.popularBooths,
    PopularBoothsResult(
      baseTime: DateTime.utc(2026, 12, 17, 3, 37),
      items: const [],
    ),
  );
}

void main() {
  const mode = String.fromEnvironment('HOME_PREVIEW', defaultValue: 'empty');
  if (!const ['empty', 'error', 'success'].contains(mode)) {
    throw ArgumentError('HOME_PREVIEW는 empty, error, success 중 하나여야 합니다.');
  }
  final router = createAppRouter(initialLocation: Routes.home);
  runApp(
    AppProviders(
      boothRepository: PreviewHomeStatesRepository(mode: mode),
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: router,
      ),
    ),
  );
}
