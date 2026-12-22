import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../components/inputs/app_search_field.dart';

/// 결제 번호 검색. 숫자 키보드와 공통 검색어 지우기 동작을 사용합니다.
class BoothPaymentSearchBar extends StatelessWidget {
  const BoothPaymentSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    this.errorText,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final String? errorText;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    child: AppSearchField(
      controller: controller,
      hintText: '결제 번호로 찾기',
      compact: true,
      lineHeight: 22 / 16,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      errorText: errorText,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
    ),
  );
}
