import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/qr_pay.dart';
import '../../../../data/repositories/booth_menu_repository.dart';
import '../../../components/feedback/feedback.dart';
import '../../../navigation/app_top_bar.dart';
import 'booth_operation_menu_list.dart';

/// 실제 운영 메뉴 화면. 진입할 때마다 서버 목록을 조회합니다.
/// 추가/편집 바텀시트(APP-74), 실시간 구독(APP-75)은 별도 작업입니다.
class BoothOperationPage extends StatefulWidget {
  const BoothOperationPage({super.key, required this.boothId, this.boothName});
  final int boothId;
  final String? boothName;

  @override
  State<BoothOperationPage> createState() => _BoothOperationPageState();
}

class _BoothOperationPageState extends State<BoothOperationPage> {
  List<PayMenu>? _menus;
  bool _loading = true;
  Object? _error;
  int _generation = 0;

  BoothMenuRepository get _repository => context.read<BoothMenuRepository>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant BoothOperationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.boothId != widget.boothId) _load();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
      _menus = null;
    });
    try {
      final menus = await _repository.menus(widget.boothId);
      if (!mounted || generation != _generation) return;
      setState(() {
        _menus = menus;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _changeSale(int menuId, bool onSale) async {
    final boothId = widget.boothId;
    final generation = _generation;
    final saved = await _repository.updateSale(boothId, menuId, onSale: onSale);
    if (!mounted || boothId != widget.boothId || generation != _generation) {
      return;
    }
    // 요청한 값으로 추측하지 않고 이름·가격·판매 상태 모두 서버 응답으로 반영합니다.
    setState(() {
      _menus = [
        for (final menu in _menus!)
          if (menu.id == menuId) saved else menu,
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              title: widget.boothName == null
                  ? '부스 운영'
                  : '${widget.boothName} 운영',
              description: '캐셔 · 반장만 볼 수 있어요',
            ),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: '메뉴를 불러오는 중'),
      );
    }
    if (_error != null) {
      return SingleChildScrollView(
        child: AppEmptyState(
          title: '메뉴를 불러오지 못했어요',
          message: '잠시 뒤에 다시 시도해 주세요.',
          icon: Icons.wifi_off,
          actionLabel: '다시 시도',
          onAction: _load,
        ),
      );
    }
    return BoothOperationMenuList(
      key: ValueKey(widget.boothId),
      menus: _menus!,
      onSaleChanged: _changeSale,
      imageUrlOf: _repository.imageUrl,
    );
  }
}
