import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/booth_payment.dart';
import '../../../../core/utils/seoul_time.dart';
import '../../../../data/repositories/booth_payment_repository.dart';
import '../../../components/feedback/feedback.dart';
import '../../../navigation/app_top_bar.dart';
import 'booth_payment_list.dart';
import 'booth_payment_search_bar.dart';

/// 운영 결제 번호 화면. 진입마다 첫 페이지를 새로 조회하며 구독은 APP-75 범위입니다.
class BoothPaymentsPage extends StatefulWidget {
  const BoothPaymentsPage({super.key, required this.boothId, this.boothName});
  final int boothId;
  final String? boothName;

  @override
  State<BoothPaymentsPage> createState() => _BoothPaymentsPageState();
}

class _BoothPaymentsPageState extends State<BoothPaymentsPage> {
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

  /// 번호 필터 계약이 확정되기 전에는 기존 조회 API의 커서를 그대로 따라갑니다.
  /// 현재 페이지에 없다는 이유로 검색 실패로 표시하지 않습니다.
  Future<BoothPayment?> _findNumber(
    int boothId,
    int number,
    int generation,
  ) async {
    String? cursor;
    final seen = <String>{};
    final today = seoulDay(DateTime.now());
    while (mounted && generation == _generation) {
      final page = await _repository.payments(boothId, cursor: cursor);
      if (!mounted || generation != _generation) return null;
      for (final payment in page.items) {
        if (payment.no == number && seoulDay(payment.paidAt) == today) {
          return payment;
        }
      }
      cursor = page.nextCursor;
      if (cursor == null) return null;
      if (!seen.add(cursor)) throw const FormatException('검색 커서가 반복됐어요');
    }
    return null;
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
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
      _nextError = null;
      _payments = const [];
      _nextCursor = null;
      _totalCount = null;
    });
    if (searchNo == null) unawaited(_loadCount(boothId, generation));
    try {
      if (searchNo != null) {
        final found = await _findNumber(boothId, searchNo, generation);
        if (!mounted || generation != _generation) return;
        setState(() {
          _payments = found == null ? const [] : [found];
          _loading = false;
        });
        return;
      }
      final page = await _repository.payments(boothId);
      if (!mounted || generation != _generation) return;
      setState(() {
        _payments = _merge(const [], page.items);
        _nextCursor = page.nextCursor;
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
        _nextCursor = page.nextCursor;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _nextError = error;
        _loadingMore = false;
      });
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
