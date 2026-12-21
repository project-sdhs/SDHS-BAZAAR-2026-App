import 'package:flutter/material.dart';

import 'package:bazaar_app/app_providers.dart';
import 'package:bazaar_app/core/router/app_router.dart';
import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/core/theme/app_theme.dart';
import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/models/booth.dart';
import 'package:bazaar_app/data/models/popular_booth.dart';
import 'package:bazaar_app/data/repositories/booth_repository.dart';

// 미리보기 전용 예시, 실제 홈은 서버의 special 부스를 사용
const previewBooths = [
  // 붐비는 부스 미리보기: 특별 부스와 다른 ID를 사용합니다.
  Booth(
    id: 201,
    name: '3-1 로제떡볶이',
    category: '분식',
    type: BoothType.normal,
    status: BoothStatus.open,
    menuCount: 4,
    minPrice: 1500,
    locationLabel: '본관 1층 로비',
  ),
  Booth(
    id: 202,
    name: '2-3 타코야끼',
    category: '간식',
    type: BoothType.normal,
    status: BoothStatus.open,
    menuCount: 6,
    minPrice: 3000,
    locationLabel: '신관 2층',
  ),
  // 특별 부스 미리보기
  Booth(
    id: 101,
    name: '학생회 굿즈샵',
    category: '굿즈',
    type: BoothType.special,
    status: BoothStatus.open,
    menuCount: 9,
    minPrice: 2000,
    locationLabel: '본관 1층 로비',
  ),
  Booth(
    id: 102,
    name: '학부모회 커피트럭',
    category: '음료',
    type: BoothType.special,
    status: BoothStatus.open,
    menuCount: 5,
    minPrice: 1500,
    locationLabel: '운동장',
  ),
];

class PreviewSpecialBoothRepository extends BoothRepository {
  PreviewSpecialBoothRepository() : super(ApiClient());

  @override
  Future<List<Booth>> booths({String sort = 'grade', String? query}) async =>
      previewBooths
          .where((booth) => query == null || booth.name.contains(query.trim()))
          .toList();

  @override
  Future<List<Booth>> featuredBooths() async =>
      previewBooths.where((booth) => booth.type == BoothType.special).toList();

  @override
  Future<int> openBoothCount() async => previewBooths.length;

  @override
  Future<PopularBoothsResult> popularBooths() async {
    return PopularBoothsResult(
      baseTime: DateTime.utc(2026, 12, 17, 3, 37),
      items: const [
        PopularBooth(
          rank: 1,
          boothId: 201,
          name: '3-1 로제떡볶이',
          paymentCount: 128,
        ),
        PopularBooth(rank: 2, boothId: 202, name: '2-3 타코야끼', paymentCount: 97),
      ],
    );
  }
}

void main() {
  final router = createAppRouter(initialLocation: Routes.home);
  runApp(
    AppProviders(
      boothRepository: PreviewSpecialBoothRepository(),
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: router,
      ),
    ),
  );
}
