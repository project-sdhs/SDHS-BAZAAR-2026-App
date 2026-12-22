import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/seoul_time.dart';
import '../../../../data/models/booth_payment.dart';
import '../../../components/credit_amount/credit_amount.dart';

/// 운영 API의 완료 결제를 서울 날짜로 골라 결제 번호 내림차순으로 표시합니다.
/// 부모 Column에서는 Expanded 안에 넣어 목록만 스크롤되게 합니다.
class BoothPaymentList extends StatelessWidget {
  const BoothPaymentList({
    super.key,
    required this.payments,
    required this.date,
    this.totalCount,
    this.useLoadedCount = true,
    this.hasMore = false,
    this.loadingMore = false,
    this.nextPageError,
    this.onLoadMore,
    this.searchedNumber,
  });

  final List<BoothPayment> payments;
  final DateTime date;
  final int? totalCount;
  final bool useLoadedCount;
  final bool hasMore;
  final bool loadingMore;
  final String? nextPageError;
  final VoidCallback? onLoadMore;
  final int? searchedNumber;

  @override
  Widget build(BuildContext context) {
    final today = seoulDay(date);
    final completed =
        payments.where((payment) => seoulDay(payment.paidAt) == today).toList()
          ..sort((a, b) {
            final number = b.no.compareTo(a.no);
            return number != 0 ? number : b.id.compareTo(a.id);
          });

    final count =
        totalCount ?? (!hasMore && useLoadedCount ? completed.length : null);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final title = Text(
                searchedNumber != null
                    ? '결제 번호 $searchedNumber'
                    : count == null
                    ? '오늘 결제'
                    : '오늘 결제 $count건',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                ),
              );
              final hint = Text(
                searchedNumber == null
                    ? '새 결제가 위에 쌓여요'
                    : '검색 결과 ${completed.length}건',
                style: AppTypography.bodySmall.copyWith(color: AppColors.muted),
              );
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child:
                    constraints.maxWidth < 260 ||
                        MediaQuery.textScalerOf(context).scale(14) > 18
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [title, hint],
                      )
                    : Row(
                        children: [
                          Expanded(child: title),
                          hint,
                        ],
                      ),
              );
            },
          ),
          Expanded(
            child: ListView.separated(
              key: const PageStorageKey('booth-payment-list'),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.zero,
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount:
                  (completed.isEmpty ? 1 : completed.length) +
                  (hasMore ? 1 : 0),
              itemBuilder: (context, index) {
                final rowCount = completed.isEmpty ? 1 : completed.length;
                if (index == rowCount) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      children: [
                        if (nextPageError != null)
                          Text(
                            nextPageError!,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        if (loadingMore)
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                semanticsLabel: '다음 결제를 불러오는 중',
                              ),
                            ),
                          )
                        else
                          TextButton(
                            onPressed: onLoadMore,
                            child: Text(
                              nextPageError == null ? '더 보기' : '다시 시도',
                            ),
                          ),
                      ],
                    ),
                  );
                }
                if (completed.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      searchedNumber == null
                          ? '아직 완료된 결제가 없어요'
                          : '오늘 결제에 $searchedNumber번이 없어요',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  );
                }
                return _PaymentRow(
                  key: ValueKey('booth-payment-${completed[index].id}'),
                  payment: completed[index],
                  latest: searchedNumber == null && index == 0,
                );
              },
              separatorBuilder: (context, index) => index < completed.length - 1
                  ? const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.surface,
                    )
                  : const SizedBox(height: 8),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({super.key, required this.payment, required this.latest});
  final BoothPayment payment;
  final bool latest;

  @override
  Widget build(BuildContext context) {
    final amount = AppCreditAmount(
      amount: payment.total,
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: AppColors.foreground,
    );
    final metadata = Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '${seoulHourMinute(payment.paidAt)} · ${payment.buyerMasked}',
          style: AppTypography.bodySmall.copyWith(color: AppColors.muted),
        ),
        if (latest)
          Container(
            constraints: const BoxConstraints(minHeight: 20),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: AppColors.weakBackground,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '방금',
              style: AppTypography.caption.copyWith(
                height: 20 / 12,
                fontWeight: FontWeight.w700,
                color: AppColors.weakForeground,
              ),
            ),
          ),
      ],
    );
    final title = Text(
      payment.itemsSummary,
      style: AppTypography.body.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.foreground,
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            key: ValueKey('booth-payment-number-${payment.id}'),
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: latest ? AppColors.primary : AppColors.weakBackground,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${payment.no}',
                  style: AppTypography.h3.copyWith(
                    fontWeight: FontWeight.w700,
                    color: latest ? AppColors.onPrimary : AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stacked =
                    constraints.maxWidth < 240 ||
                    MediaQuery.textScalerOf(context).scale(16) > 21;
                final details = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [title, const SizedBox(height: 2), metadata],
                );
                if (stacked) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [details, const SizedBox(height: 4), amount],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: details),
                    const SizedBox(width: 8),
                    amount,
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
