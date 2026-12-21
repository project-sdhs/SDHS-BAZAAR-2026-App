import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/models/booth.dart';
import 'package:bazaar_app/data/models/popular_booth.dart';
import 'package:bazaar_app/data/repositories/booth_repository.dart';

/// 서버 대신 정해 둔 값(또는 오류)을 돌려주는 부스 저장소 (테스트용).
class FakeBoothRepository extends BoothRepository {
  FakeBoothRepository({
    Future<List<PopularBooth>> Function()? popular,
    Future<List<Booth>> Function(String sort, String? query)? booths,
    this.openCount,
    this.featured,
    this.popularResponse,
  }) : _popular = popular ?? (() async => const []),
       _booths = booths ?? ((sort, query) async => const []),
       super(ApiClient());

  final Future<List<PopularBooth>> Function() _popular;
  final Future<List<Booth>> Function(String sort, String? query) _booths;
  final Future<int> Function()? openCount;
  final Future<List<Booth>> Function()? featured;

  @override
  Future<List<Booth>> featuredBooths() async =>
      featured == null ? const [] : await featured!();
  final Future<PopularBoothsResult> Function()? popularResponse;

  @override
  Future<int> openBoothCount() async {
    if (openCount != null) return openCount!();
    return (await booths()).where((booth) => booth.isOpen).length;
  }

  @override
  Future<PopularBoothsResult> popularBooths() async {
    if (popularResponse != null) return popularResponse!();
    // 테스트 전용 고정값. 실제 응답에서는 서버의 baseTime을 파싱합니다.
    return PopularBoothsResult(
      baseTime: DateTime.utc(2026, 1, 1),
      items: await _popular(),
    );
  }

  @override
  Future<List<Booth>> booths({String sort = 'grade', String? query}) =>
      _booths(sort, query);
}
