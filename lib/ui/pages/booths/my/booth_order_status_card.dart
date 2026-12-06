import 'package:flutter/material.dart';

import 'package:bazaar_app/core/theme/app_colors.dart';
import 'package:bazaar_app/core/theme/app_typography.dart';
import 'package:bazaar_app/core/utils/seoul_time.dart';
import 'package:bazaar_app/data/models/booth.dart';
import 'package:bazaar_app/ui/components/credit_amount/credit_amount.dart';
import 'package:bazaar_app/ui/components/feedback/app_dialog.dart';

class BoothOrderStatusCard extends StatefulWidget {
  const BoothOrderStatusCard({
    super.key,
    required this.status,
    required this.paymentCount,
    required this.totalCredits,
    required this.onStatusChanged,
    this.pausedAt,
    this.openTime,
    required this.orderingPaused,
  });

  // 운영 시간과 공개 여부를 반영한 서버의 status를 그대로 표시합니다.
  final BoothStatus status;
  final bool orderingPaused;
  final int paymentCount;
  final int totalCredits;

  // PATCH 응답의 pausedAt은 부모 화면에서 갱신해 전달합니다.
  final DateTime? pausedAt;

  // Asia/Seoul 기준 "10:00" 문자열을 시간대 변환 없이 표시합니다.
  final String? openTime;

  // PATCH /booths/{id}/ordering 본문의 paused 값입니다.
  final Future<void> Function(bool paused) onStatusChanged;

  @override
  State<BoothOrderStatusCard> createState() => _BoothOrderStatusCardState();
}

class _BoothOrderStatusCardState extends State<BoothOrderStatusCard> {
  bool isProcessing = false;

  bool get isOpen => widget.status == BoothStatus.open;
  bool get isPaused => isOpen && widget.orderingPaused;

  String get statusTitle => switch (widget.status) {
    BoothStatus.closed => '오늘 마감',
    BoothStatus.preparing =>
      widget.openTime == null ? '준비 중' : '준비 중 · ${widget.openTime}부터',
    BoothStatus.open => isPaused ? '주문 멈춤' : '주문 받는 중',
  };

  String get buttonTitle => isPaused ? '다시 받기' : '긴급 정지';

  Future<void> changeStatus() async {
    final previousStatus = widget.status;
    final previousPaused = widget.orderingPaused;
    final previousPausedAt = widget.pausedAt;
    // 준비 중·마감에는 접수를 열 수 없습니다.
    if (isProcessing || previousStatus != BoothStatus.open) return;
    final shouldPause = !previousPaused;

    setState(() {
      isProcessing = true;
    });

    try {
      final confirmed = await AppDialog.show(
        context,
        title: shouldPause ? '주문 접수를 정지할까요?' : '주문을 받을까요?',
        message: shouldPause
            ? '새 주문 접수를 멈춥니다. 기존 주문은 그대로 유지됩니다.'
            : '새 주문 접수를 시작합니다.',
      );

      if (!mounted || confirmed != true) {
        return;
      }

      // 확인 창이 열린 사이 마감되거나 준비 중으로 바뀌면 요청하지 않습니다.
      if (widget.status != previousStatus ||
          widget.orderingPaused != previousPaused ||
          widget.pausedAt != previousPausedAt) {
        return;
      }

      await widget.onStatusChanged(shouldPause);
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('처리하지 못했어요. 부스 상태를 다시 확인해 주세요.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAccepting = isOpen && !widget.orderingPaused;

    Color statusColor = AppColors.muted;

    if (isAccepting) {
      statusColor = AppColors.primary;
    } else if (isPaused) {
      statusColor = AppColors.danger;
    }

    // 긴급 정지: 연분홍 배경 + 빨간 글씨 / 다시 받기: 파란 배경 + 흰 글씨.
    final buttonColor = isAccepting ? AppColors.danger : AppColors.onPrimary;
    final buttonBackground = isAccepting
        ? AppColors.dangerWeak
        : AppColors.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),

      child: Container(
        width: double.infinity,

        // 높이 38인 버튼을 가운데 배치하면 위아래 여백은 각각 22 / 32.
        constraints: BoxConstraints(minHeight: isPaused ? 102 : 82),

        padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),

        decoration: BoxDecoration(
          color: isPaused ? AppColors.dangerWeak : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
        ),

        child: Row(
          children: [
            // 왼쪽: 상태 제목, 결제 건수, 금액, 정지 시각
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),

                      const SizedBox(width: 8),

                      Expanded(
                        child: Text(
                          statusTitle,
                          style: AppTypography.body.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            height: isPaused ? 26 / 17 : 27 / 17,
                            color: isPaused
                                ? AppColors.danger
                                : AppColors.foreground,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 2),

                  // 정지 카드: 제목 26 + 간격 2 + 안내 두 줄 42 + 상하 여백 32 = 102.
                  if (isPaused)
                    Text(
                      widget.pausedAt == null
                          ? '정지 시각 확인 필요 · 앱과 메뉴판에서\n결제가 막혔어요'
                          : '${seoulHourMinute(widget.pausedAt!)}부터 · 앱과 메뉴판에서\n결제가 막혔어요',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.body,
                      ),
                    )
                  else
                    SizedBox(
                      height: 21,
                      width: double.infinity,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: AppCreditAmount(
                          prefix: '오늘 결제 ${widget.paymentCount}건 · ',
                          amount: widget.totalCredits,
                          type: CreditAmountType.caption,
                          fontSize: 14,
                          coinSize: 14 * 0.82,
                          gap: 0,
                          fontWeight: FontWeight.w400,
                          tone: CreditAmountTone.muted,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // 접수 중·일시 정지만 버튼 표시. 준비 중·마감은 회색 점과 문구로 표시.
            if (isAccepting || isPaused) ...[
              const SizedBox(width: 12),

              SizedBox(
                height: 38,
                child: TextButton(
                  onPressed: isProcessing ? null : changeStatus,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: buttonColor,
                    backgroundColor: buttonBackground,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (isProcessing)
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: buttonColor,
                          ),
                        )
                      else
                        Icon(
                          isAccepting
                              ? Icons.pause_circle_filled_rounded
                              : Icons.play_circle_fill_rounded,
                          size: 18,
                          color: buttonColor,
                        ),

                      const SizedBox(width: 4),

                      Text(
                        buttonTitle,
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: buttonColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
