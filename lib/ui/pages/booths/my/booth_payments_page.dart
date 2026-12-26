import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/booth_payment.dart';
import '../../../../state/booth_live_state.dart';
import '../../../../data/repositories/booth_payment_repository.dart';
import '../../../components/feedback/feedback.dart';
import '../../../navigation/app_top_bar.dart';
import 'booth_payment_list.dart';
import 'booth_payment_search_bar.dart';
import 'booth_live_consumer.dart';
import 'booth_live_header.dart';

/// 새 결제 SSE와 5초 재조회로 완료 목록을 갱신합니다. 환불 항목은 서버 목록에서 빠집니다.
class BoothPaymentsPage extends StatefulWidget {
  const BoothPaymentsPage({super.key, required this.boothId, this.boothName});
  final int boothId;
  final String? boothName;

  @override
  State<BoothPaymentsPage> createState() => _BoothPaymentsPageState();
}

class _BoothPaymentsPageState extends State<BoothPaymentsPage>
    with BoothLiveConsumer<BoothPaymentsPage> {
  List<BoothPayment> _payments = const [];
  String? _nextCursor;
  int? _totalCount;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;
  Object? _nextError;
  int _generation = 0;
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  int? _searchNo;
  String? _inputError;
  int _windowPages = 1;
  int _pageRevision = 0;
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
      _loadingMore = false;
      _pageRevision++;
      _searchDebounce?.cancel();
      _searchDebounce = null;
      return;
    }
    if (!_liveActive) return;
    final count = live!.ops?.paymentCount;
    if (count != null && count != _totalCount) {
      setState(() => _totalCount = count);
    }
    if (refresh) unawaited(_refreshQuiet());
  }

  void _drainQuiet() {
    if (_quietQueued &&
        mounted &&
        _liveActive &&
        !_loading &&
        !_loadingMore &&
        _inputError == null &&
        !(_searchDebounce?.isActive ?? false) &&
        _quietGeneration != _generation) {
      _quietQueued = false;
      unawaited(_refreshQuiet());
    }
  }

  Future<void> _refreshQuiet() async {
    if (!mounted || !_liveActive || _inputError != null) return;
    if (_loading ||
        _loadingMore ||
        (_searchDebounce?.isActive ?? false) ||
        _quietGeneration == _generation) {
      _quietQueued = true;
      return;
    }
    if (_error != null && _payments.isEmpty) {
      await _loadFirst();
      return;
    }
    final generation = _generation;
    final pageRevision = _pageRevision;
    final boothId = widget.boothId;
    final no = _searchNo;
    final budget = no == null ? _windowPages : 1;
    _quietGeneration = generation;
    _quietQueued = false;
    final fresh = <BoothPayment>[];
    final seen = <String>{};
    String? cursor;
    try {
      for (var page = 0; page < budget; page++) {
        final result = await _repository.payments(
          boothId,
          no: no,
          cursor: cursor,
        );
        if (!mounted || !_liveActive || generation != _generation) return;
        if (_loadingMore || pageRevision != _pageRevision) {
          _quietQueued = true;
          return;
        }
        fresh.addAll(
          result.items.where((payment) => no == null || payment.no == no),
        );
        cursor = result.nextCursor;
        if (no != null || cursor == null) break;
        if (!seen.add(cursor)) throw const FormatException('갱신 커서가 반복됐어요');
      }
      setState(() {
        // 이전 목록과 합치지 않아 웹에서 환불되어 사라진 결제가 남지 않습니다.
        _payments = _merge(const [], fresh);
        _nextCursor = no == null ? cursor : null;
        _refreshError = null;
        _nextError = null;
      });
    } catch (failure) {
      if (mounted && _liveActive && generation == _generation) {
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

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _searchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = null;
    if (value.isEmpty) {
      _searchNo = null;
      _inputError = null;
      _loadFirst();
      return;
    }
    final number = int.tryParse(value);
    final valid = number != null && number > 0;
    final generation = ++_generation;
    setState(() {
      _searchNo = valid ? number : null;
      _inputError = valid ? null : '1 이상의 결제 번호를 입력해 주세요';
      _loading = valid;
      _loadingMore = false;
      _error = null;
      _nextError = null;
      _payments = const [];
      _nextCursor = null;
    });
    if (valid) {
      _searchDebounce = Timer(const Duration(milliseconds: 300), () {
        _searchDebounce = null;
        if (mounted && generation == _generation) _loadFirst();
      });
    }
  }

  void _searchSubmitted(String value) {
    if (_searchDebounce?.isActive ?? false) {
      _searchDebounce?.cancel();
      _searchDebounce = null;
      _loadFirst();
    }
    FocusScope.of(context).unfocus();
  }

  BoothPaymentRepository get _repository =>
      context.read<BoothPaymentRepository>();

  @override
  void initState() {
    super.initState();
    _loadFirst();
  }

  @override
  void didUpdateWidget(covariant BoothPaymentsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.boothId != widget.boothId) {
      _searchDebounce?.cancel();
      _searchDebounce = null;
      _searchController.clear();
      _searchNo = null;
      _inputError = null;
      _loadFirst();
    }
  }

  Future<void> _loadCount(int boothId, int generation) async {
    try {
      final count = await _repository.todayPaymentCount(boothId);
      if (!mounted || generation != _generation) return;
      setState(() => _totalCount = count);
    } catch (_) {
      // 요약 실패로 결제 목록을 막지 않습니다. 모르는 전체 건수는 표시하지 않습니다.
    }
  }

  Future<void> _loadFirst() async {
    final generation = ++_generation;
    final boothId = widget.boothId;
    final searchNo = _searchNo;
    final currentLive = live ?? context.read<BoothLiveState?>();
    _quietQueued = false;
    _windowPages = 1;
    _pageRevision++;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
      _nextError = null;
      _payments = const [];
      _nextCursor = null;
      _totalCount = currentLive?.ops?.paymentCount;
      _refreshError = null;
    });
    if (searchNo == null && currentLive == null) {
      unawaited(_loadCount(boothId, generation));
    }
    try {
      // 검색은 no를 보낸 한 번의 요청으로 처리합니다. 전체 목록을 순회하지 않습니다.
      final page = await _repository.payments(boothId, no: searchNo);
      if (!mounted || generation != _generation) return;
      setState(() {
        final items = searchNo == null
            ? page.items
            : page.items.where((payment) => payment.no == searchNo).toList();
        _payments = _merge(const [], items);
        _nextCursor = searchNo == null ? page.nextCursor : null;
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

  List<BoothPayment> _merge(
    List<BoothPayment> current,
    List<BoothPayment> incoming,
  ) {
    final byId = {for (final payment in current) payment.id: payment};
    for (final payment in incoming) {
      byId.putIfAbsent(payment.id, () => payment);
    }
    return byId.values.toList();
  }

  Future<void> _loadMore() async {
    final cursor = _nextCursor;
    if (_loading || _loadingMore || cursor == null) return;
    final generation = _generation;
    _pageRevision++;
    setState(() {
      _loadingMore = true;
      _nextError = null;
    });
    try {
      final page = await _repository.payments(widget.boothId, cursor: cursor);
      if (!mounted || generation != _generation) return;
      if (page.nextCursor == cursor) {
        throw const FormatException('다음 페이지 커서가 진행하지 않았어요');
      }
      setState(() {
        _payments = _merge(_payments, page.items);
        _windowPages++;
        _nextCursor = page.nextCursor;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _nextError = error;
        _loadingMore = false;
      });
      live?.reportDataFailure(error);
    } finally {
      if (mounted && generation == _generation) {
        _pageRevision++;
        _drainQuiet();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              title: keyboardOpen
                  ? null
                  : widget.boothName == null
                  ? '부스 결제 번호'
                  : '${widget.boothName} 운영',
              description: keyboardOpen ? null : '캐셔 · 반장만 볼 수 있어요',
              compactTitle: keyboardOpen ? '결제 번호 검색' : null,
            ),
            BoothLiveHeader(dataError: _refreshError, compact: keyboardOpen),
            BoothPaymentSearchBar(
              controller: _searchController,
              onChanged: _searchChanged,
              onSubmitted: _searchSubmitted,
              errorText: _inputError,
            ),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (_inputError != null) return const SizedBox.shrink();
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: '결제 목록을 불러오는 중'),
      );
    }
    if (_error != null) {
      return SingleChildScrollView(
        child: AppEmptyState(
          title: _searchNo == null ? '결제 목록을 불러오지 못했어요' : '결제 번호를 검색하지 못했어요',
          message: '잠시 뒤에 다시 시도해 주세요.',
          icon: Icons.wifi_off,
          actionLabel: '다시 시도',
          onAction: _loadFirst,
        ),
      );
    }
    return BoothPaymentList(
      payments: _payments,
      searchedNumber: _searchNo,
      date: DateTime.now(),
      totalCount: _totalCount,
      useLoadedCount: false,
      hasMore: _nextCursor != null,
      loadingMore: _loadingMore,
      nextPageError: _nextError == null ? null : '다음 결제를 불러오지 못했어요',
      onLoadMore: _loadMore,
    );
  }
}
