import '../../../../tool/preview_booth.dart' as preview;

import 'package:bazaar_app/core/theme/app_theme.dart';
import 'package:bazaar_app/core/theme/app_colors.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_payment_search_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('검색바는 좌우 16, 높이 48, 모서리 14, 아이콘 22를 사용한다', (tester) async {
    tester.view.physicalSize = const Size(390, 734);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: BoothPaymentSearchBar(
            controller: controller,
            onChanged: (_) {},
            onSubmitted: (_) {},
          ),
        ),
      ),
    );
    final field = find.byType(InputDecorator);
    final rect = tester.getRect(field);
    expect(rect.left, 16);
    expect(rect.right, 374);
    expect(rect.height, 48);
    final decoration = tester.widget<InputDecorator>(field).decoration;
    expect(decoration.fillColor, AppColors.surface);
    expect(
      (decoration.enabledBorder as OutlineInputBorder).borderRadius,
      BorderRadius.circular(14),
    );
    final icon = find.byIcon(Icons.search);
    expect(tester.getSize(icon), const Size(22, 22));
    expect(tester.getTopLeft(icon).dx, 30);
    expect(decoration.hintText, '결제 번호로 찾기');
    final hint = tester.getRect(find.text('결제 번호로 찾기'));
    expect(hint.left - rect.left, 44);
    expect(hint.top - rect.top, 13);
    expect(hint.height, 22);
    expect(hint.left - tester.getRect(icon).right, 8);
    expect(decoration.hintStyle!.fontSize, 16);
    expect(decoration.hintStyle!.color, AppColors.muted);
    expect(
      decoration.contentPadding,
      const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('390×734 미리보기에서 검색바는 위 251·아래 435에 위치한다', (tester) async {
    tester.view.physicalSize = const Size(390, 734);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const preview.BoothPreviewPage(),
      ),
    );
    final rect = tester.getRect(find.byType(InputDecorator));
    expect(rect.top, 251);
    expect(rect.height, 48);
    expect(734 - rect.bottom, 435);
    expect(tester.takeException(), isNull);
  });
}
