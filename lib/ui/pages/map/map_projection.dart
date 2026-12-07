import 'dart:ui';

/// 층 지도 이미지를 [viewport] 안에 가로:세로 비율([aspectRatio])을 지키며
/// 가운데 맞췄을 때 차지하는 영역 (BoxFit.contain 과 같음).
Rect floorImageRect(Size viewport, double aspectRatio) {
  assert(aspectRatio > 0);
  final width = viewport.width;
  final height = viewport.height;
  if (width / height > aspectRatio) {
    final imageWidth = height * aspectRatio;
    return Rect.fromLTWH((width - imageWidth) / 2, 0, imageWidth, height);
  }
  final imageHeight = width / aspectRatio;
  return Rect.fromLTWH(0, (height - imageHeight) / 2, width, imageHeight);
}

/// API 좌표 `x` · `y`(층 지도 이미지 기준 비율 0~1)를 화면 위치로 바꿉니다.
///
/// 지도 좌표 → 화면 위치 계산은 여기 한 곳에서만 합니다. 지도를 확대 · 이동하게 되면
/// 이 함수만 바꾸면 됩니다. (3D 지도는 엔진이 방 위치를 직접 주므로 쓰지 않습니다.)
Offset projectMapPoint(
  double x,
  double y,
  Size viewport, {
  required double aspectRatio,
}) {
  final image = floorImageRect(viewport, aspectRatio);
  return Offset(image.left + x * image.width, image.top + y * image.height);
}
