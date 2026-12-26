import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/api/api_client.dart';
import '../data/api/server_event.dart';
import '../data/models/booth_ops.dart';
import '../data/repositories/booth_live_repository.dart';

/// 결제는 SSE, 아직 운영진 이벤트가 없는 상태·메뉴·환불은 5초 재조회 신호를 보냅니다.
class BoothLiveState extends ChangeNotifier {
  BoothLiveState(
    this.repository,
    this.boothId, {
    this.interval = const Duration(seconds: 5),
  });
  final BoothLiveRepository repository;
  final int boothId;
  final Duration interval;
  BoothOps? ops;
  Object? error;
  bool active = false;
  bool connected = false;
  bool blocked = false;
  int revision = 0;
  String? _lastEventId;
  Duration _retry = const Duration(seconds: 3);
  Timer? _poll;
  Timer? _reconnect;
  StreamSubscription<ServerEvent>? _subscription;
  int _generation = 0;
  int _opsRevision = 0;
  int? _readingGeneration;
  bool _readAgain = false;
  int? _mutatingGeneration;
  bool get _mutating => _mutatingGeneration == _generation;
  bool _disposed = false;

  void setActive(bool value) {
    if (_disposed || value == active || (value && blocked)) return;
    active = value;
    _generation++;
    _opsRevision++;
    _readAgain = false;
    _poll?.cancel();
    _reconnect?.cancel();
    _poll = null;
    _reconnect = null;
    unawaited(_subscription?.cancel());
    _subscription = null;
    connected = false;
    if (value) {
      _open();
      _poll = Timer.periodic(interval, (_) => refresh());
      refresh();
    }
    notifyListeners();
  }

  void retry() {
    if (_disposed) return;
    if (blocked) ops = null;
    blocked = false;
    if (active) {
      refresh();
    } else {
      setActive(true);
    }
  }

  void refresh() {
    if (!active || _disposed || blocked) return;
    revision++;
    notifyListeners();
    unawaited(_readOps());
  }

  Future<void> _readOps() async {
    if (_readingGeneration == _generation || _mutating) {
      _readAgain = true;
      return;
    }
    final generation = _generation;
    _readingGeneration = generation;
    _readAgain = false;
    final request = ++_opsRevision;
    try {
      final fresh = await repository.ops(boothId);
      if (_disposed ||
          !active ||
          generation != _generation ||
          request != _opsRevision) {
        return;
      }
      ops = fresh;
      error = null;
      notifyListeners();
    } catch (failure) {
      if (!_disposed &&
          active &&
          generation == _generation &&
          request == _opsRevision) {
        _failure(failure);
      }
    } finally {
      if (_readingGeneration == generation) {
        _readingGeneration = null;
        if (_readAgain && !_disposed && active && !_mutating) {
          _readAgain = false;
          unawaited(_readOps());
        }
      }
    }
  }

  Future<void> changeOrdering(bool paused) async {
    if (!active || blocked || _mutating) return;
    final generation = _generation;
    _opsRevision++;
    _mutatingGeneration = generation;
    try {
      final fresh = await repository.ordering(boothId, paused);
      if (_disposed || !active || generation != _generation) return;
      ops = fresh;
      error = null;
      notifyListeners();
    } catch (failure) {
      if (!_disposed && generation == _generation) _failure(failure);
      rethrow;
    } finally {
      if (_mutatingGeneration == generation) _mutatingGeneration = null;
      if (!_disposed && active && generation == _generation) refresh();
    }
  }

  void reportDataFailure(Object failure) {
    if (failure is ApiException &&
        [401, 403, 404].contains(failure.statusCode)) {
      _failure(failure);
    }
  }

  void _failure(Object failure) {
    error = failure;
    if (failure is ApiException &&
        [401, 403, 404].contains(failure.statusCode)) {
      blocked = true;
      setActive(false);
    }
    if (!_disposed) notifyListeners();
  }

  void _open() {
    if (!active || _disposed || blocked) return;
    final generation = _generation;
    var acknowledged = false;
    _subscription = repository
        .events(boothId, lastEventId: _lastEventId)
        .listen(
          (event) {
            if (_disposed || !active || generation != _generation) return;
            if (event.id != null) {
              _lastEventId = event.id!.isEmpty ? null : event.id;
            }
            if (event.retry != null) {
              final ms = event.retry!.inMilliseconds.clamp(1000, 30000);
              _retry = Duration(milliseconds: ms);
            }
            connected = true;
            if ((!acknowledged && (event.id != null || event.data != null)) ||
                event.data != null &&
                    ['payment.created', 'resync'].contains(event.type)) {
              acknowledged = true;
              // 재연결·이력 재전송에도 수치를 더하지 않고 서버 확정값을 다시 읽습니다.
              refresh();
            } else {
              notifyListeners();
            }
          },
          onError: (Object failure) {
            if (_disposed || !active || generation != _generation) return;
            _failure(failure);
            _scheduleReconnect(generation);
          },
          onDone: () => _scheduleReconnect(generation),
          cancelOnError: true,
        );
  }

  void _scheduleReconnect(int generation) {
    if (_disposed ||
        !active ||
        blocked ||
        generation != _generation ||
        _reconnect != null) {
      return;
    }
    connected = false;
    notifyListeners();
    _reconnect = Timer(_retry, () {
      _reconnect = null;
      _open();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    active = false;
    _generation++;
    _poll?.cancel();
    _reconnect?.cancel();
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
