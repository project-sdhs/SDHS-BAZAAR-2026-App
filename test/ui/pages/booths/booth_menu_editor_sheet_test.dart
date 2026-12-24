import 'package:flutter/services.dart';

import 'dart:async';
import 'dart:convert';

import 'package:bazaar_app/core/theme/app_theme.dart';
import 'package:bazaar_app/data/models/menu_draft.dart';
import 'package:bazaar_app/data/models/qr_pay.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_menu_editor_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const menu = PayMenu(
  id: 301,
  name: '타코야끼 8알',
  price: 3000,
  onSale: true,
  sortOrder: 1,
  description: '소스 3종 중 선택',
);

Future<void> open(
  WidgetTester tester, {
  PayMenu? initial = menu,
  required Future<PayMenu> Function(MenuDraft) save,
  Future<MenuPhoto?> Function()? pick,
  double scale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => BoothMenuEditorSheet.show(
              context,
              menu: initial,
              onSave: save,
              onPickPhoto: pick,
            ),
            child: const Text('열기'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('열기'));
  await tester.pumpAndSettle();
}

Future<void> saveButton(WidgetTester tester) async {
  await tester.ensureVisible(find.text('저장하기'));
  await tester.tap(find.text('저장하기'));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('5MB를 넘거나 지원하지 않는 사진 형식은 거절한다', () {
    expect(
      () =>
          MenuPhoto(name: 'menu.png', bytes: Uint8List(MenuPhoto.maxBytes + 1)),
      throwsFormatException,
    );
    final png = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
    expect(
      () => MenuPhoto(name: 'menu.gif', bytes: png),
      throwsFormatException,
    );
    expect(
      () => MenuPhoto(name: 'menu.jpg', bytes: png),
      throwsFormatException,
    );
    expect(
      () => MenuPhoto(name: 'menu.png', bytes: Uint8List(0)),
      throwsFormatException,
    );
  });

  setUpAll(() async {
    final loader = FontLoader('Pretendard');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/Pretendard-$weight.ttf'));
    }
    await loader.load();
  });
  testWidgets('수정 폼의 제목·사진·라벨·입력칸 치수를 이미지대로 표시한다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await open(tester, save: (_) async => menu);
    final handle = tester.getTopLeft(
      find.byKey(const ValueKey('AppBottomSheet.dragHandle')),
    );
    final top = handle.dy - 8;
    final title = tester.getRect(find.text('메뉴 수정'));
    expect(title.left, 20);
    expect(title.top - top, 34);
    expect(title.height, 30);
    final close = tester.getRect(find.byIcon(Icons.close));
    expect(close.left, 346);
    expect(close.top - top, 37);
    final photo = tester.getRect(find.byKey(const ValueKey('menu-photo')));
    expect(photo.left, 20);
    expect(photo.top - top, 83);
    expect(photo.size, const Size(72, 72));
    final name = tester.getRect(find.byKey(const ValueKey('menu-name')));

    expect(name.top - top, 198);
    expect(name.width, 350);
    expect(name.height, 48);
    expect(tester.getTopLeft(find.text('가격 (크레딧)')).dy - top, 260);
    expect(find.text('7/30'), findsOneWidget);
    expect(find.text('10/40'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('이름·가격·설명을 검증하고 글자 수를 즉시 갱신한다', (tester) async {
    var saves = 0;
    await open(
      tester,
      initial: null,
      save: (_) async {
        saves++;
        return menu;
      },
    );
    await saveButton(tester);
    expect(find.text('메뉴 이름을 입력해 주세요.'), findsOneWidget);
    expect(find.text('가격은 1~100,000 크레딧으로 입력해 주세요.'), findsOneWidget);
    expect(saves, 0);
    await tester.enterText(find.byKey(const ValueKey('menu-name')), '김밥');
    await tester.pump();
    expect(find.text('2/30'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('menu-name')),
      List.filled(35, '가').join(),
    );
    await tester.pump();
    expect(find.text('30/30'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('menu-description')),
      List.filled(45, '나').join(),
    );
    await tester.pump();
    expect(find.text('40/40'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('저장 실패 후 입력을 유지하고 재시도에 정리한 값을 전달한다', (tester) async {
    var fail = true;
    MenuDraft? draft;
    await open(
      tester,
      save: (value) async {
        draft = value;
        if (fail) throw Exception('실패');
        return menu;
      },
    );
    await tester.enterText(
      find.byKey(const ValueKey('menu-name')),
      '  수정 메뉴  ',
    );
    await tester.enterText(find.byKey(const ValueKey('menu-price')), '4200');
    await saveButton(tester);
    expect(find.textContaining('저장하지 못했어요'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('menu-name')))
          .controller!
          .text,
      '  수정 메뉴  ',
    );
    fail = false;
    await saveButton(tester);
    expect(draft!.name, '수정 메뉴');
    expect(draft!.price, 4200);
    expect(find.byType(BoothMenuEditorSheet), findsNothing);
  });

  testWidgets('저장 중 중복 누르기와 입력 변경을 막는다', (tester) async {
    final pending = Completer<PayMenu>();
    var calls = 0;
    await open(
      tester,
      save: (_) {
        calls++;
        return pending.future;
      },
    );
    await tester.ensureVisible(find.text('저장하기'));
    await tester.tap(find.text('저장하기'));
    await tester.tap(find.text('저장하기'));
    await tester.pump();
    expect(calls, 1);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('menu-name')))
          .enabled,
      isFalse,
    );
    pending.complete(menu);
    await tester.pumpAndSettle();
    expect(find.byType(BoothMenuEditorSheet), findsNothing);
  });

  testWidgets('사진을 선택하고 저장 콜백에 원본 바이트를 전달한다', (tester) async {
    final photo = MenuPhoto(
      name: 'menu.png',
      bytes: base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      ),
    );
    MenuDraft? saved;
    await open(
      tester,
      pick: () async => photo,
      save: (draft) async {
        saved = draft;
        return menu;
      },
    );
    await tester.tap(find.text('사진 바꾸기'));
    await tester.pumpAndSettle();
    await saveButton(tester);
    expect(saved!.photo!.bytes, photo.bytes);
  });

  testWidgets('사진 선택 실패나 취소는 기존 메뉴 입력을 지우지 않는다', (tester) async {
    var fail = true;
    await open(
      tester,
      pick: () async {
        if (fail) throw const FormatException('사진은 5MB 이하로 선택해 주세요.');
        return null;
      },
      save: (_) async => menu,
    );
    await tester.tap(find.text('사진 바꾸기'));
    await tester.pumpAndSettle();
    expect(find.text('사진은 5MB 이하로 선택해 주세요.'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('사진 바꾸기'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('menu-name')))
          .controller!
          .text,
      menu.name,
    );
  });

  testWidgets('좁은 화면·큰 글자·키보드에서도 마지막 저장 버튼까지 스크롤한다', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await open(tester, scale: 2, save: (_) async => menu);
    await tester.ensureVisible(find.text('저장하기'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  for (final amount in [0, 1, 100000, 100001]) {
    testWidgets('가격 $amount의 API 범위를 저장 전에 검사한다', (tester) async {
      var calls = 0;
      await open(
        tester,
        save: (_) async {
          calls++;
          return menu;
        },
      );
      await tester.enterText(
        find.byKey(const ValueKey('menu-price')),
        '$amount',
      );
      await saveButton(tester);
      final valid = amount >= 1 && amount <= 100000;
      expect(calls, valid ? 1 : 0);
      expect(
        find.text('가격은 1~100,000 크레딧으로 입력해 주세요.'),
        valid ? findsNothing : findsOneWidget,
      );
    });
  }
}
