import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/router/app_router.dart';
import 'app_providers.dart';
import 'core/theme/app_theme.dart';
import 'data/auth/auth_session.dart';
import 'data/auth/token_storage.dart';

/// 앱의 뿌리 위젯: 테마와 라우터를 연결합니다.
class BazaarApp extends StatefulWidget {
  const BazaarApp({super.key, this.initialLocation, this.authSession});

  /// 처음 보여줄 경로. 테스트에서 특정 화면부터 시작할 때만 넘깁니다.
  final String? initialLocation;

  /// 로그인 토큰. 없으면 기기 보안 저장소를 쓰는 것을 만듭니다. 테스트에서만 넘깁니다.
  final AuthSession? authSession;

  @override
  State<BazaarApp> createState() => _BazaarAppState();
}

class _BazaarAppState extends State<BazaarApp> {
  // 라우터와 서버 호출이 같은 로그인 상태를 보도록 여기서 하나만 만듭니다.
  late final AuthSession _auth =
      widget.authSession ?? AuthSession(storage: SecureTokenStorage());

  late final GoRouter _router = createAppRouter(
    initialLocation: widget.initialLocation,
    auth: _auth,
  );

  @override
  void dispose() {
    _router.dispose();
    if (widget.authSession == null) _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppProviders(
      authSession: _auth,
      child: MaterialApp.router(
        title: '디지텍 바자회',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: _router,
      ),
    );
  }
}
