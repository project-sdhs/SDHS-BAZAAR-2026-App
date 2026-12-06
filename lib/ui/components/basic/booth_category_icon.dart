import 'package:flutter/material.dart';

/// 부스 카테고리(관리자가 적는 글자) → 아이콘.
///
/// 아는 카테고리에만 아이콘을 붙이고, 모르는 값(`기타` 등)은 [fallback] 을 씁니다.
/// `특별부스` 는 카테고리가 아니라 부스 종류(`type: special`)라 여기 없습니다.
abstract final class BoothCategoryIcon {
  static const IconData fallback = Icons.storefront;

  static const Map<String, IconData> known = {
    '분식': Icons.ramen_dining,
    '간식': Icons.bakery_dining,
    '음료': Icons.local_cafe,
    '한식': Icons.rice_bowl,
    '굿즈': Icons.shopping_bag,
    '체험': Icons.sports_esports,
    '전시': Icons.palette,
  };

  static IconData of(String category) => known[category.trim()] ?? fallback;
}
