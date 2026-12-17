import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/api/api_client.dart';
import '../../../data/auth/google_login.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../components/buttons/buttons.dart';
import '../../components/feedback/feedback.dart';
// [뒤로 이동 추가] 공통 상단바를 로그인 화면에 연결합니다.
import '../../navigation/app_top_bar.dart';

/// 로그인 화면 (APP-15). 지금은 Google 로그인만 있습니다.
///
/// 카카오 · Apple 은 키가 준비되면 버튼을 추가합니다.
/// 로그인에 성공하면 홈으로 가고, 뒤로 가도 로그인 화면으로 돌아오지 않습니다.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  /// 학생에게 학교 계정으로 로그인하라고 알리는 문구
  static const String schoolAccountNotice =
      '재학생은 학교 Google 계정(@sdh.hs.kr)으로 로그인해 주세요.';

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _loading = false;

  Future<void> _signInWithGoogle() async {
    final google = context.read<GoogleLogin>();
    final auth = context.read<AuthRepository>();
    setState(() => _loading = true);
    try {
      final idToken = await google.idToken();
      // 계정 선택 창을 닫았으면 아무것도 하지 않습니다.
      if (idToken == null) return;
      await auth.signInWithGoogle(idToken);
      if (!mounted) return;
      // [리뷰 2] 로그인 완료 후 뒤로 가도 로그인으로 돌아오지 않도록 기록을 교체
      context.go(Routes.home);
    } on GoogleLoginException catch (error) {
      _showError(error.message);
    } on ApiException catch (error) {
      _showError(error.message);
    } on ApiNetworkException catch (error) {
      _showError(error.message);
    } on FormatException {
      _showError('로그인 응답을 읽지 못했어요. 잠시 뒤 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    AppToast.show(context, message: message, type: AppToastType.error);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        // 아래 안전 영역은 BottomCTA 가 직접 챙깁니다.
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // [뒤로 이동 수정] 기존 제목/설명을 상단바로 표시
            const AppTopBar(title: '로그인', description: '바자회 크레딧을 쓰려면 로그인해 주세요'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.s16),
                children: [
                  Image.asset(
                    'assets/images/school_logo.png',
                    height: 40,
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.contain,
                    semanticLabel: '서울디지텍고등학교',
                  ),
                  if (kDebugMode) ...[
                    const SizedBox(height: AppSpacing.s32),
                    AppButton(
                      '로그인 없이 홈으로 (개발용)',
                      variant: AppButtonVariant.light,
                      onPressed: () => context.go(Routes.home),
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    AppButton(
                      '버튼 카탈로그 (개발용)',
                      variant: AppButtonVariant.light,
                      onPressed: () => context.push(Routes.devButtons),
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    AppButton(
                      '입력 · 피드백 카탈로그 (개발용)',
                      variant: AppButtonVariant.light,
                      onPressed: () => context.push(Routes.devInputFeedback),
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    AppButton(
                      '부스 카드 카탈로그 (개발용)',
                      variant: AppButtonVariant.light,
                      onPressed: () => context.push(Routes.devBoothView),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
              ),
              child: Text(
                LoginPage.schoolAccountNotice,
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(color: AppColors.muted),
              ),
            ),
            BottomCTA(
              buttons: [
                AppButton(
                  'Google 계정으로 로그인',
                  loading: _loading,
                  onPressed: _signInWithGoogle,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
