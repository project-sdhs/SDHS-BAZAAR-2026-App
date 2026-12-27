import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../state/booth_live_state.dart';
import 'booth_order_status_card.dart';

class BoothLiveHeader extends StatelessWidget {
  const BoothLiveHeader({super.key, this.dataError, this.compact = false});
  final Object? dataError;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final live = context.watch<BoothLiveState?>();
    if (live == null || compact) return const SizedBox.shrink();
    final ops = live.ops;
    final failed = live.error != null || dataError != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (ops != null)
          BoothOrderStatusCard(
            status: ops.status,
            orderingPaused: ops.orderingPaused,
            pausedAt: ops.pausedAt,
            paymentCount: ops.paymentCount,
            totalCredits: ops.amount,
            onStatusChanged: live.changeOrdering,
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  failed
                      ? '최신 갱신에 실패했어요. 마지막 정보를 표시해요.'
                      : live.connected
                      ? '새 결제는 실시간 · 운영 변경은 5초마다 갱신해요'
                      : '새 결제 연결 중 · 운영 변경은 5초마다 갱신해요',
                  style: AppTypography.caption.copyWith(
                    color: failed ? AppColors.danger : AppColors.muted,
                  ),
                ),
              ),
              if (failed)
                IconButton(
                  tooltip: '최신 정보 다시 불러오기',
                  onPressed: live.refresh,
                  icon: const Icon(Icons.refresh, size: 20),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
