import 'dart:async';

import 'package:bazaar_app/core/theme/app_colors.dart';
import 'package:bazaar_app/data/models/qr_pay.dart';
import 'package:bazaar_app/ui/components/credit_amount/credit_amount.dart';
import 'package:bazaar_app/ui/pages/booths/my/booth_operation_menu_list.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../tool/preview_booth.dart' as preview;

const sample = [
  PayMenu(id: 1, name: '타코야끼 8알', price: 3000, onSale: true, sortOrder: 1),
  PayMenu(id: 2, name: '라무네', price: 2000, onSale: false, sortOrder: 2),
];

Finder row(int id) => find.byKey(ValueKey('booth-menu-$id'));
Finder toggle(int id) =>
    find.descendant(of: row(id), matching: find.byType(CupertinoSwitch));

Widget page({
  List<PayMenu> initial = sample,
  Future<void> Function(int, bool)? save,
  Future<void> Function()? add,
  Future<void> Function(PayMenu)? edit,
  double scale = 1,
}) {
  var menus = initial;
  return MaterialApp(
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: StatefulBuilder(
          builder: (context, setState) => BoothOperationMenuList(
            menus: menus,
            onSaleChanged: (id, value) async {
              await save?.call(id, value);
              if (context.mounted) {
                setState(() {
                  menus = [
                    for (final menu in menus)
                      menu.id == id
                          ? PayMenu.fromJson({
                              ...menu.toJson(),
                              'onSale': value,
                            })
                          : menu,
                  ];
                });
              }
            },
            onAddMenu: add ?? () async {},
            onEditMenu: edit ?? (_) async {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('48 사진·12 모서리·62 내용 시작·판매 상태 색·공통 코인을 표시한다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(page());
    final image = find.descendant(of: row(1), matching: find.byType(ClipRRect));
    expect(tester.getSize(image), const Size(48, 48));
    expect(
      tester.widget<ClipRRect>(image).borderRadius,
      BorderRadius.circular(12),
    );
    expect(tester.getTopLeft(image).dx, 16);
    expect(tester.getTopLeft(find.text('타코야끼 8알')).dx, 16 + 62);
    expect(tester.getTopLeft(find.text('판매 중')).dx, 16 + 245);
    expect(tester.widget<Text>(find.text('타코야끼 8알')).style!.fontSize, 17);
    expect(tester.widget<Text>(find.text('라무네')).style!.color, AppColors.muted);
    expect(tester.widget<Text>(find.text('품절')).style!.color, AppColors.danger);
    final amount = tester.widget<AppCreditAmount>(
      find.descendant(of: row(2), matching: find.byType(AppCreditAmount)),
    );
    expect(amount.amount, 2000);
    expect(amount.soldOut, isTrue);
    expect(amount.showCoin, isTrue);
    final opacities = tester.widgetList<Opacity>(
      find.descendant(of: row(2), matching: find.byType(Opacity)),
    );
    expect(
      opacities.where((widget) => widget.opacity == 0.4).length,
      greaterThanOrEqualTo(2),
    );
    expect(
      tester.widget<CupertinoSwitch>(toggle(1)).activeTrackColor,
      AppColors.primary,
    );
    expect(
      tester.widget<CupertinoSwitch>(toggle(2)).inactiveTrackColor,
      AppColors.border,
    );
  });

  testWidgets('저장 중에는 중복 조작을 막고 성공 후에만 품절로 전환한다', (tester) async {
    final response = Completer<void>();
    final calls = <(int, bool)>[];
    await tester.pumpWidget(
      page(
        save: (id, value) {
          calls.add((id, value));
          return response.future;
        },
      ),
    );
    await tester.tap(toggle(1));
    await tester.pump();
    expect(calls, [(1, false)]);
    expect(tester.widget<CupertinoSwitch>(toggle(1)).value, isTrue);
    expect(tester.widget<CupertinoSwitch>(toggle(1)).onChanged, isNull);
    expect(
      tester
          .widget<TextButton>(find.byKey(const ValueKey('booth-menu-add')))
          .onPressed,
      isNull,
    );
    response.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoSwitch>(toggle(1)).value, isFalse);
    expect(
      tester.widget<Text>(find.text('타코야끼 8알')).style!.color,
      AppColors.muted,
    );
    expect(find.text('품절'), findsNWidgets(2));
  });

  testWidgets('저장 실패 시 기존 판매 상태를 유지하고 다시 조작할 수 있다', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      page(
        save: (_, _) async {
          calls++;
          throw Exception('오프라인');
        },
      ),
    );
    await tester.tap(toggle(1));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(tester.widget<CupertinoSwitch>(toggle(1)).value, isTrue);
    expect(tester.widget<CupertinoSwitch>(toggle(1)).onChanged, isNotNull);
    expect(find.text('판매 상태를 바꾸지 못했어요. 다시 시도해 주세요.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('품절 스위치를 켜면 다시 판매 중으로 표시한다', (tester) async {
    await tester.pumpWidget(page());
    await tester.tap(toggle(2));
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoSwitch>(toggle(2)).value, isTrue);
    expect(
      tester.widget<Text>(find.text('라무네')).style!.color,
      AppColors.foreground,
    );
    expect(find.text('품절'), findsNothing);
  });

  testWidgets('추가·수정 콜백에 정확한 메뉴를 전달하고 편집 중 중복 실행을 막는다', (tester) async {
    final response = Completer<void>();
    var adds = 0;
    final edits = <int>[];
    await tester.pumpWidget(
      page(
        add: () async {
          adds++;
        },
        edit: (menu) {
          edits.add(menu.id);
          return response.future;
        },
      ),
    );
    await tester.tap(find.text('+ 메뉴 추가'));
    await tester.pumpAndSettle();
    expect(adds, 1);
    await tester.tap(find.text('라무네'));
    await tester.pump();
    expect(edits, [2]);
    expect(tester.widget<CupertinoSwitch>(toggle(1)).onChanged, isNull);
    response.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoSwitch>(toggle(1)).onChanged, isNotNull);
  });

  testWidgets('빈 목록에서도 추가 버튼을 사용할 수 있다', (tester) async {
    var adds = 0;
    await tester.pumpWidget(
      page(
        initial: [],
        add: () async {
          adds++;
        },
      ),
    );
    expect(find.text('등록된 메뉴가 없어요'), findsOneWidget);
    await tester.tap(find.text('+ 메뉴 추가'));
    await tester.pumpAndSettle();
    expect(adds, 1);
  });

  testWidgets('좁은 화면과 큰 글자에서도 넘치지 않고 세로 스크롤된다', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      page(
        scale: 2,
        initial: [
          for (var i = 1; i <= 20; i++)
            PayMenu(
              id: i,
              name: '아주 긴 이름의 치즈 타코야끼 메뉴',
              price: 3500,
              onSale: true,
              sortOrder: i,
            ),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scroll.position.pixels, greaterThan(0));
    expect(tester.takeException(), isNull);
  });
  testWidgets('미리보기에서 메뉴를 추가하고 저장한 이름과 가격이 목록에 반영된다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: preview.BoothPreviewPage()),
    );
    await tester.tap(find.text('메뉴 · 품절'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ 메뉴 추가'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '타코야끼 12알');
    await tester.enterText(find.byType(TextFormField).at(1), '4200');
    await tester.ensureVisible(find.text('저장하기'));
    await tester.tap(find.text('저장하기'));
    await tester.pumpAndSettle();
    final list = tester.widget<BoothOperationMenuList>(
      find.byType(BoothOperationMenuList),
    );
    expect(list.menus.last.name, '타코야끼 12알');
    expect(list.menus.last.price, 4200);
    expect(list.menus.last.onSale, isTrue);
    expect(tester.takeException(), isNull);
  });
}
