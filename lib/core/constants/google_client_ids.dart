/// Google 로그인 OAuth 클라이언트 ID (GCP 프로젝트 `sdhs-bazaar-2026`). 공개 값이라 코드에 둡니다.
///
/// Android 는 클라이언트 ID 를 코드에 넣지 않습니다. 패키지 이름(`com.projectsdhs.bazaar_app`)과
/// 서명 키 SHA-1 이 등록된 Android 클라이언트로 앱을 알아봅니다. 지금은 관리자 Mac 의 디버그 키만
/// 등록돼 있어서, 다른 컴퓨터에서 빌드한 Android 앱은 Google 로그인이 되지 않습니다.
abstract final class GoogleClientIds {
  /// 웹 클라이언트. 앱이 `serverClientId` 로 넘기고, 서버가 ID 토큰의 audience 로 확인합니다.
  static const String web =
      '987239212536-d3dg9i2g0dec25lpo80lmv79c93qg12m.apps.googleusercontent.com';

  /// iOS 클라이언트 (번들 ID `com.projectsdhs.bazaarApp`).
  /// `ios/Runner/Info.plist` 의 URL 스킴(거꾸로 쓴 이 값)과 짝입니다.
  static const String ios =
      '987239212536-82j9eh78a8abb6hjt48hgo3h62ha6m51.apps.googleusercontent.com';
}
