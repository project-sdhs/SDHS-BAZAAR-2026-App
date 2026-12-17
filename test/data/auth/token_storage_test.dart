import 'package:bazaar_app/data/auth/token_storage.dart';
import 'package:bazaar_app/data/models/auth_tokens.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/auth_fixtures.dart';

void main() {
  test('SecureTokenStorage: 두 토큰을 한 키에 저장하고 읽고 지운다', () async {
    final values = <String, String>{};
    FlutterSecureStorage.setMockInitialValues(values);
    final storage = SecureTokenStorage();

    expect(await storage.read(), isNull);

    await storage.write(signedInTokens);
    expect(values.keys, ['auth.tokens']);
    final read = await storage.read();
    expect(read!.accessToken, 'access-1');
    expect(read.refreshToken, 'refresh-1');

    await storage.clear();
    expect(values, isEmpty);
    expect(await storage.read(), isNull);
  });

  test('SecureTokenStorage: 모양이 깨진 값은 없는 것으로 본다', () async {
    FlutterSecureStorage.setMockInitialValues({
      'auth.tokens': '{"accessToken":',
    });
    expect(await SecureTokenStorage().read(), isNull);

    FlutterSecureStorage.setMockInitialValues({
      'auth.tokens': '{"accessToken":"a"}',
    });
    expect(await SecureTokenStorage().read(), isNull);
  });

  test('AuthTokens.fromJson: 토큰이 없으면 FormatException', () {
    expect(AuthTokens.fromJson(tokenJson('a', 'r')).refreshToken, 'r');
    expect(
      () => AuthTokens.fromJson({'accessToken': 'a', 'refreshToken': ''}),
      throwsFormatException,
    );
  });
}
