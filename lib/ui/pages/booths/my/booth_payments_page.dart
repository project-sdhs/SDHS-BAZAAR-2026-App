import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/booth_payment.dart';
import '../../../../data/repositories/booth_payment_repository.dart';
import '../../../components/feedback/feedback.dart';
import '../../../navigation/app_top_bar.dart';
import 'booth_payment_list.dart';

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
    if (oldWidget.boothId != widget.boothId) _loadFirst();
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
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
      _nextError = null;
      _payments = const [];
      _nextCursor = null;
      _totalCount = null;
    });
    unawaited(_loadCount(boothId, generation));
    try {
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
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              title: widget.boothName == null
                  ? '부스 결제 번호'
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
        child: CircularProgressIndicator(semanticsLabel: '결제 목록을 불러오는 중'),
      );
    }
    if (_error != null) {
      return SingleChildScrollView(
        child: AppEmptyState(
          title: '결제 목록을 불러오지 못했어요',
          message: '잠시 뒤에 다시 시도해 주세요.',
          icon: Icons.wifi_off,
          actionLabel: '다시 시도',
          onAction: _loadFirst,
        ),
      );
    }
    return BoothPaymentList(
      payments: _payments,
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
