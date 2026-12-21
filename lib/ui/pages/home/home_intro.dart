import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../components/basic/app_skeleton.dart';

class HomeIntro extends StatelessWidget {
  const HomeIntro({super.key, required this.openBoothCount, this.onRetry});

  final Future<int> openBoothCount;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    // 높이를 고정하지 않아 큰 글자 설정에서도 문장이 잘리지 않습니다.
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder<int>(
            future: openBoothCount,
            builder: (context, snapshot) {
              // 새로고침 중에도 이전 숫자 대신 로딩 자리를 표시합니다.
              if (snapshot.connectionState != ConnectionState.done) {
                return Semantics(
                  label: '열린 부스 정보를 불러오는 중',
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: 0.7,
                      child: AppSkeleton(
                        height:
                            MediaQuery.textScalerOf(context).scale(24) * 1.5,
                      ),
                    ),
                  ),
                );
              }
              final title = Text(
                snapshot.hasError
                    ? '부스 정보를 불러오지 못했어요'
                    : '오늘 열린 부스 ${snapshot.data}곳',
                style: const TextStyle(
                  fontFamily: 'Pretendard',
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  height: 36 / 24,
                  color: AppColors.foreground,
                ),
              );
              if (snapshot.hasError && onRetry != null) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    TextButton(onPressed: onRetry, child: const Text('다시 시도')),
                  ],
                );
              }
              return title;
            },
          ),
          const SizedBox(height: 6),
          const Text(
            '지금 가장 붐비는 곳부터 보여드려요',
            style: TextStyle(
              fontFamily: 'Pretendard',
              fontSize: 16,
              height: 24 / 16,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
