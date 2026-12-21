import '../api/api_client.dart';
import '../models/qr_pay.dart';

/// 운영 메뉴 조회와 저장. 판매 상태는 서버 응답이 기준입니다.
class BoothMenuRepository {
  BoothMenuRepository(this._api);
  final ApiClient _api;

  /// 서버가 정한 메뉴 표시 순서를 그대로 유지합니다.
  Future<List<PayMenu>> menus(int boothId) async {
    final body = await _api.getJson('/booths/$boothId/menus');
    if (body is! Map<String, Object?> || body['items'] is! List) {
      throw const FormatException('메뉴 목록 응답에 items가 없어요');
    }
    return (body['items']! as List).map(_menu).toList(growable: false);
  }

  String? imageUrl(String? path) =>
      path == null ? null : '${_api.baseUrl}$path';

  Future<PayMenu> createMenu(
    int boothId, {
    required Map<String, Object?> body,
  }) async => _menu(await _api.postJson('/booths/$boothId/menus', body: body));

  Future<PayMenu> updateMenu(
    int boothId,
    int menuId, {
    required Map<String, Object?> body,
  }) async =>
      _menu(await _api.patchJson('/booths/$boothId/menus/$menuId', body: body));

  Future<PayMenu> updateSale(
    int boothId,
    int menuId, {
    required bool onSale,
  }) async {
    final menu = _menu(
      await _api.patchJson(
        '/booths/$boothId/menus/$menuId/sale',
        body: {'onSale': onSale},
      ),
    );
    if (menu.id != menuId) throw const FormatException('판매 상태 응답의 메뉴 ID가 달라요');
    return menu;
  }

  PayMenu _menu(Object? value) {
    if (value is! Map<String, Object?>) {
      throw const FormatException('메뉴 응답 형식이 올바르지 않아요');
    }
    return PayMenu.fromJson(value);
  }

  void close() => _api.close();
}
