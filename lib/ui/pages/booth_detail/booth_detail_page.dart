import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/booth_detail.dart';
import '../../components/buttons/buttons.dart';
import '../../navigation/app_top_bar.dart';
import 'booth_sample.dart';
import 'widgets/booth_detail_tab_bar.dart';
import 'widgets/booth_info_header.dart';
import 'widgets/booth_intro_card.dart';
import 'widgets/booth_menu_section.dart';
import 'widgets/booth_operator_tile.dart';

/// 부스 상세. 스크롤해서 기본 정보가 가려지면 상단 바에 부스 이름이 붙고,
/// 그 아래에 `메뉴 · 소개 · 운영진` 탭이 고정됩니다. 탭을 누르면 해당 영역으로 스크롤해요.
class BoothDetailPage extends StatefulWidget {
  const BoothDetailPage({super.key, required this.boothId});

  final String boothId;

  @override
  State<BoothDetailPage> createState() => _BoothDetailPageState();
}

class _BoothDetailPageState extends State<BoothDetailPage> {
  static const Duration _scrollDuration = Duration(milliseconds: 300);

  /// 영역 사이 간격. 탭으로 이동했을 때 탭 바 아래 여백도 이 값이에요.
  static const double _sectionGap = AppSpacing.s24;

  final ScrollController _scroll = ScrollController();
  final GlobalKey _headerKey = GlobalKey();
  final GlobalKey _menuKey = GlobalKey();
  final Map<BoothDetailTab, GlobalKey> _sectionKeys = {
    for (final tab in BoothDetailTab.values) tab: GlobalKey(),
  };

  bool _collapsed = false;
  BoothDetailTab _selected = BoothDetailTab.menu;

  /// 탭을 눌러 이동하는 동안에는 스크롤 위치로 탭을 바꾸지 않아요.
  bool _jumping = false;

  /// 마지막 영역도 탭 바 바로 아래까지 올라올 수 있게 붙이는 아래 여백.
  double _tailSpace = 0;

  BoothDetail get _booth => sampleBooth;

  /// 화면에 실제로 있는 영역만, 탭 순서대로.
  List<BoothDetailTab> get _tabs => [
    BoothDetailTab.menu,
    if (_booth.description != null) BoothDetailTab.intro,
    if (_booth.operators.isNotEmpty) BoothDetailTab.operators,
  ];

  /// 스크롤 순서 (위 → 아래). 기본 정보 바로 아래 소개 · 운영진, 그 다음 메뉴.
  List<BoothDetailTab> get _flow => [
    if (_booth.description != null) BoothDetailTab.intro,
    if (_booth.operators.isNotEmpty) BoothDetailTab.operators,
    BoothDetailTab.menu,
  ];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// [key] 영역의 맨 위가 스크롤 영역 맨 위에 닿는 스크롤 위치.
  double? _offsetOf(GlobalKey key) {
    final object = key.currentContext?.findRenderObject();
    if (object == null || !object.attached) return null;
    return RenderAbstractViewport.of(object)
        .getOffsetToReveal(object, 0)
        .offset;
  }

  /// 탭 바 아래에 [tab] 영역이 붙는 스크롤 위치.
  double? _targetOf(BoothDetailTab tab) {
    final offset = _offsetOf(_sectionKeys[tab]!);
    return offset == null ? null : offset - BoothDetailTabBar.height;
  }

  /// 기본 정보(사진 · 이름 · 위치)의 끝이 탭 바 아래로 들어가는 스크롤 위치.
  double? get _collapseOffset {
    final top = _offsetOf(_headerKey);
    final size = _headerKey.currentContext?.size;
    if (top == null || size == null) return null;
    return top + size.height - BoothDetailTabBar.height;
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    final offset = position.pixels;
    final collapseAt = _collapseOffset;
    final collapsed = collapseAt != null && offset >= collapseAt;

    var selected = _selected;
    if (!_jumping) {
      if (offset >= position.maxScrollExtent - 1) {
        selected = _flow.last;
      } else {
        selected = _flow.first;
        for (final tab in _flow) {
          final target = _targetOf(tab);
          if (target != null && offset >= target - 1) selected = tab;
        }
      }
    }

    if (collapsed != _collapsed || selected != _selected) {
      setState(() {
        _collapsed = collapsed;
        _selected = selected;
      });
    }
  }

  Future<void> _jumpTo(BoothDetailTab tab) async {
    final target = _targetOf(tab);
    if (target == null || !_scroll.hasClients) return;
    final position = _scroll.position;
    setState(() => _selected = tab);
    _jumping = true;
    try {
      await _scroll.animateTo(
        target.clamp(position.minScrollExtent, position.maxScrollExtent),
        duration: _scrollDuration,
        curve: Curves.easeOutCubic,
      );
    } finally {
      _jumping = false;
    }
  }

  /// 메뉴(마지막 영역) 높이가 바뀌면 아래 여백을 다시 계산합니다.
  void _updateTailSpace(double viewportHeight) {
    final menuHeight = _menuKey.currentContext?.size?.height;
    if (menuHeight == null) return;
    final space = math.max(
      0.0,
      viewportHeight -
          BoothDetailTabBar.height -
          _sectionGap -
          menuHeight -
          AppSpacing.s24,
    );
    if ((space - _tailSpace).abs() > 0.5 && mounted) {
      setState(() => _tailSpace = space);
    }
  }

  Widget _section(BoothDetailTab tab, Widget child) => Padding(
    key: _sectionKeys[tab],
    padding: const EdgeInsets.only(top: _sectionGap),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final booth = _booth;
    final intro = booth.description;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppTopBar(
              compactTitle: _collapsed ? booth.name : null,
              onShare: () {
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('공유는 준비 중이에요')));
              },
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  WidgetsBinding.instance.addPostFrameCallback(
                    (_) => _updateTailSpace(constraints.maxHeight),
                  );
                  return Stack(
                    children: [
                      NotificationListener<SizeChangedLayoutNotification>(
                        onNotification: (_) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            _updateTailSpace(constraints.maxHeight);
                            _onScroll();
                          });
                          return true;
                        },
                        child: SingleChildScrollView(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screenHorizontal,
                            AppSpacing.s8,
                            AppSpacing.screenHorizontal,
                            AppSpacing.s24,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              BoothInfoHeader(key: _headerKey, booth: booth),
                              if (intro != null)
                                _section(
                                  BoothDetailTab.intro,
                                  BoothIntroCard(markdown: intro),
                                ),
                              if (booth.operators.isNotEmpty)
                                _section(
                                  BoothDetailTab.operators,
                                  BoothOperatorSection(
                                    operators: booth.operators,
                                  ),
                                ),
                              _section(
                                BoothDetailTab.menu,
                                SizeChangedLayoutNotifier(
                                  child: BoothMenuSection(
                                    key: _menuKey,
                                    menus: booth.menus,
                                  ),
                                ),
                              ),
                              SizedBox(height: _tailSpace),
                            ],
                          ),
                        ),
                      ),
                      if (_collapsed)
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: BoothDetailTabBar(
                            tabs: _tabs,
                            selected: _selected,
                            menuCount: booth.menus.length,
                            onSelected: _jumpTo,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomCTA(
        buttons: [
          AppButton(
            '지도에서 보기',
            variant: AppButtonVariant.light,
            onPressed: () => context.go(Routes.map),
          ),
          AppButton(
            'QR로 결제',
            enabled: booth.isOpen,
            onPressed: () => context.go(Routes.pay),
          ),
        ],
      ),
    );
  }
}
