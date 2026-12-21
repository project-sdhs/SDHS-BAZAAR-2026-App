Map<String, Object?> boothPaymentJson(
  int no, {
  DateTime? paidAt,
  String buyerMasked = '이*원',
}) => {
  'id': 5800 + no,
  'no': no,
  'items': [
    {'name': '치즈 타코야끼 6알', 'quantity': 2},
  ],
  'itemsSummary': '치즈 타코야끼 6알 × 2',
  'total': 7000,
  'paidAt': (paidAt ?? DateTime.utc(2026, 12, 18, 3, 41)).toIso8601String(),
  'buyerMasked': buyerMasked,
};
