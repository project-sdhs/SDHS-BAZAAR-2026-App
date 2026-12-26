import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/repositories/booth_live_repository.dart';
import '../../../../state/booth_live_state.dart';
import '../../../components/feedback/feedback.dart';
import '../../../navigation/app_top_bar.dart';

/// 팝업 확인 창은 계속 갱신하고, 다른 페이지에 가려지거나 백그라운드일 때 중단합니다.
class BoothLiveScope extends StatefulWidget {
  const BoothLiveScope({
    super.key,
    required this.boothId,
    required this.observer,
    required this.child,
  });
  final int boothId;
  final RouteObserver<PageRoute<dynamic>> observer;
  final Widget child;
  @override
  State<BoothLiveScope> createState() => _BoothLiveScopeState();
}

class _BoothLiveScopeState extends State<BoothLiveScope>
    with WidgetsBindingObserver, RouteAware {
  late BoothLiveState _state;
  PageRoute<dynamic>? _route;
  bool _visible = true;
  bool _resumed = true;
  @override
  void initState() {
    super.initState();
    _state = BoothLiveState(
      context.read<BoothLiveRepository>(),
      widget.boothId,
    );
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _resumed = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  void _sync() => _state.setActive(_visible && _resumed);
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic> && route != _route) {
      widget.observer.unsubscribe(this);
      _route = route;
      widget.observer.subscribe(this, route);
      _visible = route.isCurrent;
    }
    _sync();
  }

  @override
  void didUpdateWidget(covariant BoothLiveScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.boothId != widget.boothId) {
      _state.dispose();
      _state = BoothLiveState(
        context.read<BoothLiveRepository>(),
        widget.boothId,
      );
      _sync();
    }
  }

  @override
  void didPush() {
    _visible = true;
    _sync();
  }

  @override
  void didPopNext() {
    _visible = true;
    _sync();
  }

  @override
  void didPushNext() {
    _visible = false;
    _sync();
  }

  @override
  void didPop() {
    _visible = false;
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.observer.unsubscribe(this);
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: _state,
    child: ListenableBuilder(
      listenable: _state,
      child: widget.child,
      builder: (_, child) => _state.blocked
          ? Scaffold(
              body: SafeArea(
                child: Column(
                  children: [
                    const AppTopBar(title: '부스 운영'),
                    Expanded(
                      child: SingleChildScrollView(
                        child: AppEmptyState(
                          title: '부스 접근을 확인해 주세요',
                          message: '로그인이나 운영 권한이 바뀌었을 수 있어요.',
                          icon: Icons.lock_outline,
                          actionLabel: '다시 확인',
                          onAction: _state.retry,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : child!,
    ),
  );
}
