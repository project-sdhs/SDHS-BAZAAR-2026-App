import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'data/api/api_client.dart';
import 'data/auth/auth_session.dart';
import 'data/auth/google_login.dart';
import 'data/auth/token_storage.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/booth_repository.dart';
import 'data/repositories/class_repository.dart';
import 'data/repositories/payment_repository.dart';
import 'data/repositories/recent_search_store.dart';
import 'state/credit_store.dart';
import 'state/recent_search_state.dart';

/// 앱 전체에서 한 번만 만들어 여러 화면이 함께 쓰는 상태.
///
/// 화면 안에서 만들면 화면을 닫을 때마다 사라지므로 여기서 만듭니다.
class AppProviders extends StatelessWidget {
  const AppProviders({
    super.key,
    required this.child,
    this.recentSearchStore,
    this.authSession,
    this.authRepository,
    this.googleLogin,
    this.boothRepository,
    this.paymentRepository,
    this.classRepository,
  });

  final Widget child;

  /// 최근 검색어를 저장할 곳. 없으면 앱을 끄면 사라지는 메모리 저장소를 씁니다.
  final RecentSearchStore? recentSearchStore;

  /// 로그인 토큰. 서버를 부르는 모든 `ApiClient` 가 이것으로 토큰을 붙이고 갱신합니다.
  /// 실제 앱은 `BazaarApp` 이 기기 보안 저장소를 쓰는 것을 넘깁니다 (라우터도 같은 것을 봐야 해서).
  /// 없으면 앱을 끄면 사라지는 메모리 저장소로 만듭니다 (테스트 · 미리보기).
  final AuthSession? authSession;

  /// 로그인 · 로그아웃 서버 호출. 없으면 서버(`ApiClient`)를 부릅니다.
  final AuthRepository? authRepository;

  /// Google 계정 선택 창. 없으면 `google_sign_in` 플러그인을 씁니다. 테스트에서만 가짜를 넘깁니다.
  final GoogleLogin? googleLogin;

  /// 부스 서버 호출. 없으면 서버(`ApiClient`)를 부릅니다.
  final BoothRepository? boothRepository;

  /// 크레딧 · 충전 · QR 결제 서버 호출. 없으면 서버(`ApiClient`)를 부릅니다.
  /// 테스트 · 미리보기에서만 가짜 저장소를 넘깁니다.
  final PaymentRepository? paymentRepository;

  /// 반 인원 서버 호출. 없으면 서버(`ApiClient`)를 부릅니다.
  final ClassRepository? classRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        if (authSession case final session?)
          ChangeNotifierProvider<AuthSession>.value(value: session)
        else
          ChangeNotifierProvider<AuthSession>(
            create: (_) => AuthSession(storage: MemoryTokenStorage()),
          ),
        if (authRepository case final repository?)
          Provider<AuthRepository>.value(value: repository)
        else
          Provider<AuthRepository>(
            create: (context) {
              final session = context.read<AuthSession>();
              return AuthRepository(ApiClient(auth: session), session);
            },
            dispose: (_, repository) => repository.close(),
          ),
        Provider<GoogleLogin>.value(
          value: googleLogin ?? const PluginGoogleLogin(),
        ),
        if (boothRepository case final repository?)
          Provider<BoothRepository>.value(value: repository)
        else
          Provider<BoothRepository>(
            create: (context) =>
                BoothRepository(ApiClient(auth: context.read<AuthSession>())),
            dispose: (_, repository) => repository.close(),
          ),
        if (paymentRepository case final repository?)
          Provider<PaymentRepository>.value(value: repository)
        else
          Provider<PaymentRepository>(
            create: (context) =>
                PaymentRepository(ApiClient(auth: context.read<AuthSession>())),
            dispose: (_, repository) => repository.close(),
          ),
        if (classRepository case final repository?)
          Provider<ClassRepository>.value(value: repository)
        else
          Provider<ClassRepository>(
            create: (context) =>
                ClassRepository(ApiClient(auth: context.read<AuthSession>())),
            dispose: (_, repository) => repository.close(),
          ),
        // 내 잔액 · 공개 설정. 처음 쓰는 화면이 열릴 때 서버에서 읽습니다.
        ChangeNotifierProvider<CreditStore>(
          create: (context) =>
              CreditStore(context.read<PaymentRepository>())..load(),
        ),
        ChangeNotifierProvider<RecentSearchState>(
          create: (_) =>
              RecentSearchState(recentSearchStore ?? MemoryRecentSearchStore())
                ..load(),
        ),
      ],
      child: child,
    );
  }
}
