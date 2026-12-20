import '../api/api_client.dart';
import '../models/qr_pay.dart';

/// 문서에 있는 운영 메뉴 저장 API. 최초 목록 조회는 별도 계약 확인이 필요합니다.
/// 요청 스키마가 제공되지 않아 body는 호출자가 확정한 본문을 그대로 전달합니다.
class BoothMenuRepository {
  BoothMenuRepository(this._api);
  final ApiClient _api;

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
    required Map<String, Object?> body,
  }) async => _menu(
    await _api.patchJson('/booths/$boothId/menus/$menuId/sale', body: body),
  );

  PayMenu _menu(Object? value) {
    if (value is! Map<String, Object?>) {
      throw const FormatException('메뉴 응답 형식이 올바르지 않아요');
    }
    return PayMenu.fromJson(value);
  }

  void close() => _api.close();
}
