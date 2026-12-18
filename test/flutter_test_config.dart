import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

/// 모든 테스트 파일보다 먼저 실행됩니다 (flutter_test 가 이 파일 이름을 찾아 부릅니다).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // 테스트에는 기기 보안 저장소(키체인 · 키스토어)가 없어서, 테스트마다 빈 메모리 저장소로 바꿉니다.
  // 이렇게 하지 않으면 `BazaarApp()` 이 저장된 로그인을 읽다가 응답을 받지 못해 멈춥니다.
  setUp(() => FlutterSecureStorage.setMockInitialValues(<String, String>{}));
  await testMain();
}
