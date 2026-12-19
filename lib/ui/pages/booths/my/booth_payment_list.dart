import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/seoul_time.dart';
import '../../../../data/models/credit_transaction.dart';
import '../../../../data/models/payment.dart';
import '../../../components/credit_amount/credit_amount.dart';

/// API 계약이 정해지면 서버 응답을 이 표시용 데이터로 변환합니다.
/// no는 서버에서 차감 완료 시 확정한 부스 결제 번호이며 앱에서 다시 매기지 않습니다.
class BoothPaymentListItem {
  BoothPaymentListItem({
    required this.id,
    required this.no,
    required this.status,
    required this.paidAt,
    required this.payerName,
    required this.total,
    required List<PaymentLine> items,
  }) : items = List.unmodifiable(items),
       assert(no > 0),
       assert(total >= 0);

  final int id;
  final int no;
  final TransactionStatus status;
  final DateTime paidAt;
  final String payerName;
  final int total;
  final List<PaymentLine> items;

  String get menuLabel => items
      .map(
        (item) =>
            item.quantity == 1 ? item.name : '${item.name} × ${item.quantity}',
      )
      .join(' · ');
}

/// 이름 전체가 화면이나 접근성 문구에 노출되지 않게 합니다.
String maskBoothPayerName(String name) {
  final letters = name.trim().characters.toList();
  if (letters.isEmpty) return '이름 없음';
  if (letters.length == 1) return '*';
  if (letters.length == 2) return '${letters.first}*';
  return '${letters.first}${List.filled(letters.length - 2, '*').join()}${letters.last}';
}

/// 부모 화면이 최신 데이터를 전달하면 완료된 오늘 결제만 최신순으로 다시 표시합니다.
/// date는 UTC 등 시간대가 있는 현재 시각이며, 오늘의 경계는 서울 날짜입니다.
/// 남은 화면 높이가 정해지도록 부모 Column에서는 Expanded 안에 넣습니다.
/// 전체 오늘 목록을 전달받는 UI입니다. API 페이지 나누기는 계약 확정 후 연결합니다.
class BoothPaymentList extends StatelessWidget {
  const BoothPaymentList({
    super.key,
    required this.payments,
    required this.date,
  });

  final List<BoothPaymentListItem> payments;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final today = seoulDay(date);
    final completed =
        payments
            .where(
              (payment) =>
                  payment.status == TransactionStatus.completed &&
                  seoulDay(payment.paidAt) == today,
            )
            .toList()
          ..sort((a, b) {
            final time = b.paidAt.compareTo(a.paidAt);
            if (time != 0) return time;
            final number = b.no.compareTo(a.no);
            return number != 0 ? number : b.id.compareTo(a.id);
          });

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final title = Text(
                '오늘 결제 ${completed.length}건',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                ),
              );
              final hint = Text(
                '새 결제가 위에 쌓여요',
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
            child: completed.isEmpty
                ? Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        '아직 완료된 결제가 없어요',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    key: const PageStorageKey('booth-payment-list'),
                    padding: EdgeInsets.zero,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: completed.length,
                    itemBuilder: (context, index) => _PaymentRow(
                      key: ValueKey('booth-payment-${completed[index].id}'),
                      payment: completed[index],
                      latest: index == 0,
                    ),
                    separatorBuilder: (context, index) => const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.surface,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({super.key, required this.payment, required this.latest});
  final BoothPaymentListItem payment;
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
          '${seoulHourMinute(payment.paidAt)} · ${maskBoothPayerName(payment.payerName)}',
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
      payment.menuLabel,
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
