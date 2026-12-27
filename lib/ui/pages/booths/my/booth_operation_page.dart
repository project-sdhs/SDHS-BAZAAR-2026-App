import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/qr_pay.dart';
import '../../../../data/models/menu_draft.dart';
import '../../../../data/repositories/booth_menu_repository.dart';
import '../../../components/feedback/feedback.dart';
import '../../../navigation/app_top_bar.dart';
import 'booth_operation_menu_list.dart';
import 'booth_menu_editor_sheet.dart';
import 'booth_live_consumer.dart';
import 'booth_live_header.dart';

/// 실제 운영 메뉴 화면. 진입할 때마다 서버 목록을 조회합니다.
/// 메뉴 추가·수정·사진 업로드와 운영 변경 자동 갱신을 함께 처리합니다.
class BoothOperationPage extends StatefulWidget {
  const BoothOperationPage({
    super.key,
    required this.boothId,
    this.boothName,
    this.onPickPhoto,
  });
  final int boothId;
  final String? boothName;

  /// 생략하면 시트의 기기 사진 선택기를 사용합니다.
  final Future<MenuPhoto?> Function()? onPickPhoto;

  @override
  State<BoothOperationPage> createState() => _BoothOperationPageState();
}

class _BoothOperationPageState extends State<BoothOperationPage>
    with BoothLiveConsumer<BoothOperationPage> {
  List<PayMenu>? _menus;
  bool _loading = true;
  Object? _error;
  int _generation = 0;
  // 사진 선택기로 앱이 잠시 가려져도 편집 세션은 유지합니다.
  int _editorEpoch = 0;
  int _writeEpoch = 0;
  int _writes = 0;
  int? _quietGeneration;
  bool _quietQueued = false;
  Object? _refreshError;

  bool get _liveActive =>
      live != null && live!.active && live!.boothId == widget.boothId;
  @override
  void onLiveUpdate(bool refresh) {
    if (live != null && !live!.active) {
      // 숨겨지기 전 시작한 조회는 복귀 후 최신 목록을 덮어쓰지 않습니다.
      _generation++;
      _quietGeneration = null;
      _quietQueued = false;
      _loading = false;
      return;
    }
    if (refresh && _liveActive) unawaited(_refreshQuiet());
  }

  void _drainQuiet() {
    if (_quietQueued &&
        mounted &&
        _liveActive &&
        !_loading &&
        _writes == 0 &&
        _quietGeneration != _generation) {
      _quietQueued = false;
      unawaited(_refreshQuiet());
    }
  }

  Future<void> _refreshQuiet() async {
    if (!mounted || !_liveActive) return;
    if (_loading || _writes > 0 || _quietGeneration == _generation) {
      _quietQueued = true;
      return;
    }
    if (_menus == null) {
      await _load();
      return;
    }
    final generation = _generation;
    final writeEpoch = _writeEpoch;
    _quietGeneration = generation;
    _quietQueued = false;
    try {
      final fresh = await _repository.menus(widget.boothId);
      if (!mounted || !_liveActive || generation != _generation) return;
      if (_writes > 0 || writeEpoch != _writeEpoch) {
        _quietQueued = true;
        return;
      }
      setState(() {
        _menus = fresh;
        _refreshError = null;
      });
    } catch (failure) {
      if (mounted &&
          _liveActive &&
          generation == _generation &&
          writeEpoch == _writeEpoch) {
        setState(() => _refreshError = failure);
        live?.reportDataFailure(failure);
      }
    } finally {
      if (_quietGeneration == generation) {
        _quietGeneration = null;
        _drainQuiet();
      }
    }
  }

  BoothMenuRepository get _repository => context.read<BoothMenuRepository>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant BoothOperationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.boothId != widget.boothId) {
      _editorEpoch++;
      _load();
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    _quietQueued = false;
    setState(() {
      _loading = true;
      _error = null;
      _refreshError = null;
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
      live?.reportDataFailure(error);
    } finally {
      if (mounted && generation == _generation) _drainQuiet();
    }
  }

  Future<void> _changeSale(int menuId, bool onSale) async {
    final boothId = widget.boothId;
    final generation = _generation;
    _writeEpoch++;
    _writes++;
    try {
      final saved = await _repository.updateSale(
        boothId,
        menuId,
        onSale: onSale,
      );
      if (!mounted || boothId != widget.boothId || generation != _generation) {
        return;
      }
      setState(() {
        _menus = [
          for (final menu in _menus!)
            if (menu.id == menuId) saved else menu,
        ];
      });
    } catch (error) {
      if (mounted && boothId == widget.boothId && generation == _generation) {
        live?.reportDataFailure(error);
      }
      rethrow;
    } finally {
      _writeEpoch++;
      _writes--;
      if (mounted && generation == _generation) {
        live?.refresh();
        _drainQuiet();
      }
    }
  }

  bool _isCurrent(int boothId, int generation) =>
      mounted && widget.boothId == boothId && generation == _editorEpoch;

  void _reflectMenu(PayMenu saved) {
    setState(() {
      final items = _menus!;
      _menus = items.any((menu) => menu.id == saved.id)
          ? [
              for (final menu in items)
                if (menu.id == saved.id) saved else menu,
            ]
          : [...items, saved];
    });
  }

  Future<void> _editMenu([PayMenu? menu]) async {
    final boothId = widget.boothId;
    final generation = _editorEpoch;
    final repository = _repository;
    // 시트가 열려 있는 동안 생성 성공 ID를 유지하여 사진 재시도로 중복 생성하지 않습니다.
    PayMenu? persisted = menu;
    void requireCurrent() {
      if (!_isCurrent(boothId, generation)) {
        throw const MenuSaveException('부스 화면이 바뀌었어요. 시트를 닫고 다시 열어 주세요.');
      }
    }

    await BoothMenuEditorSheet.show(
      context,
      menu: menu,
      imageUrl: repository.imageUrl(menu?.imageUrl),
      onPickPhoto: widget.onPickPhoto,
      onSave: (draft) async {
        requireCurrent();
        _writeEpoch++;
        _writes++;
        try {
          final previous = persisted;
          final saved = previous == null
              ? await repository.createMenu(boothId, body: draft.toJson())
              : await repository.updateMenu(
                  boothId,
                  previous.id,
                  body: draft.toJson(),
                );
          persisted = saved;
          requireCurrent();
          // 사진이 실패해도 이미 성공한 메뉴 정보와 ID는 보존합니다.
          _reflectMenu(saved);
          final photo = draft.photo;
          if (photo == null) return saved;
          final String imageUrl;
          try {
            imageUrl = await repository.uploadMenuPhoto(
              boothId,
              saved.id,
              photo,
            );
          } catch (error) {
            requireCurrent();
            throw MenuSaveException(
              '메뉴 정보는 저장됐지만 사진을 올리지 못했어요. 다시 저장하면 같은 메뉴에 사진을 다시 올립니다.',
              cause: error,
            );
          }
          requireCurrent();
          // 이름·가격 등은 Menu 응답, 사진 경로는 업로드 응답의 서버 값입니다.
          final complete = PayMenu.fromJson({
            ...saved.toJson(),
            'imageUrl': imageUrl,
          });
          persisted = complete;
          _reflectMenu(complete);
          return complete;
        } catch (error) {
          if (_isCurrent(boothId, generation)) {
            final cause = error is MenuSaveException ? error.cause : error;
            if (cause != null) live?.reportDataFailure(cause);
          }
          rethrow;
        } finally {
          _writeEpoch++;
          _writes--;
          if (_isCurrent(boothId, generation)) {
            live?.refresh();
            _drainQuiet();
          }
        }
      },
    );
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
            BoothLiveHeader(
              dataError: _refreshError,
              compact: MediaQuery.viewInsetsOf(context).bottom > 0,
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
      onAddMenu: () => _editMenu(),
      onEditMenu: _editMenu,
      imageUrlOf: _repository.imageUrl,
    );
  }
}
