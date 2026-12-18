import '../api/api_client.dart';
import '../models/booth.dart';
import '../models/popular_booth.dart';

/// 부스 관련 서버 호출.
class BoothRepository {
  BoothRepository(this._api);

  final ApiClient _api;

  /// 부스 목록 (`GET /booths?sort=grade|popular&q=`). 서버가 준 순서 그대로입니다.
  ///
  /// [query] 를 주면 서버가 부스 이름 · 반 이름 · 메뉴 이름에서 부분 일치로 찾습니다
  /// (공백 무시, 앞뒤 공백을 뺀 1~30자. 넘으면 400).
  /// 응답 모양이 다르면 [FormatException] 을 던집니다.
  Future<List<Booth>> booths({String sort = 'grade', String? query}) async {
    final q = query?.trim();
    final items = await _boothItems({
      'sort': sort,
      if (q != null && q.isNotEmpty) 'q': q,
    });
    return items.map((item) => Booth.fromJson(item)).toList();
  }

  /// 홈 특별 부스. 서버의 관리자 지정 featuredOrder 순서를 유지합니다.
  Future<List<Booth>> featuredBooths() async {
    final body = await _api.getJson('/booths/featured');
    return _items(body, '특별 부스').map(Booth.fromJson).toList();
  }

  /// 열린 부스 전체 목록의 개수. 별도의 개수 API는 사용하지 않습니다.
  Future<int> openBoothCount() async =>
      (await _boothItems({'status': 'open'})).length;

  Future<List<Map<String, Object?>>> _boothItems(
    Map<String, String> query,
  ) async => _items(await _api.getJson('/booths', query: query), '부스 목록');

  /// 앱이 끝날 때 HTTP 연결을 닫습니다.
  void close() => _api.close();

  /// 순위와 서버의 통계 기준 시각을 한 응답으로 보존합니다.
  Future<PopularBoothsResult> popularBooths() async {
    final body = await _api.getJson('/booths/popular');
    final items = _items(body, '인기 부스');
    if (body is! Map<String, Object?>) {
      throw const FormatException('인기 부스 응답이 올바르지 않아요');
    }
    final value = body['baseTime'];
    final baseTime = value is String ? DateTime.tryParse(value) : null;
    if (baseTime == null || !baseTime.isUtc) {
      throw const FormatException('인기 부스 응답에 시간대가 있는 baseTime이 필요해요');
    }
    final booths = items.map((item) => PopularBooth.fromJson(item)).toList();
    booths.sort((a, b) => a.rank.compareTo(b.rank));
    return PopularBoothsResult(baseTime: baseTime, items: booths);
  }

  /// 서버가 준 상대 경로를 앱이 쓰는 서버 주소와 합친 이미지 주소.
  String? imageUrl(String? path) =>
      path == null ? null : '${_api.baseUrl}$path';

  List<Map<String, Object?>> _items(Object? body, String what) {
    if (body is! Map<String, Object?> || body['items'] is! List) {
      throw FormatException('$what 응답에 items 가 없어요');
    }
    return (body['items']! as List).map((item) {
      if (item is! Map<String, Object?>) {
        throw FormatException('$what 항목이 올바르지 않아요');
      }
      return item;
    }).toList();
  }
}
