import 'dart:async';

import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/api/server_event.dart';
import 'package:bazaar_app/data/models/booth_ops.dart';
import 'package:bazaar_app/data/repositories/booth_live_repository.dart';
import 'package:bazaar_app/state/booth_live_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/booth_live_fixtures.dart';

class LiveFake extends BoothLiveRepository {
  LiveFake() : super(ApiClient(), fakeOpsRepository());
  int reads = 0;
  final lastIds = <String?>[];
  final streams = <StreamController<ServerEvent>>[];
  Future<BoothOps> Function()? read;
  Future<BoothOps> Function(bool)? write;
  @override
  Future<BoothOps> ops(int boothId) {
    reads++;
    return read?.call() ??
        Future.value(BoothOps.fromJson(boothOpsJson(boothId)));
  }

  @override
  Future<BoothOps> ordering(int boothId, bool paused) =>
      write?.call(paused) ??
      Future.value(BoothOps.fromJson(boothOpsJson(boothId, paused: paused)));
  @override
  Stream<ServerEvent> events(int boothId, {String? lastEventId}) {
    lastIds.add(lastEventId);
    final stream = StreamController<ServerEvent>(sync: true);
    streams.add(stream);
    return stream.stream;
  }

  @override
  void close() {
    for (final stream in streams) {
      unawaited(stream.close());
    }
    super.close();
  }
}

void main() {
  testWidgets('5초 갱신·커서 재연결·resync 후 재조회하며 수치를 중복 가산하지 않는다', (tester) async {
    final repo = LiveFake();
    final state = BoothLiveState(repo, 23);
    addTearDown(repo.close);
    state.setActive(true);
    await tester.pump();
    expect(repo.reads, 1);
    repo.streams.last.add(const ServerEvent(id: 'boot-8'));
    await tester.pump();
    expect(state.connected, isTrue);
    final before = repo.reads;
    await tester.pump(const Duration(seconds: 5));
    expect(repo.reads, before + 1);
    unawaited(repo.streams.last.close());
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(repo.lastIds, [null, 'boot-8']);
    repo.streams.last.add(
      const ServerEvent(id: 'new-1', type: 'resync', data: '{}'),
    );
    await tester.pump();
    expect(state.ops!.paymentCount, 3);
    repo.streams.last.add(
      const ServerEvent(id: 'new-2', type: 'payment.created', data: '{}'),
    );
    repo.streams.last.add(
      const ServerEvent(id: 'new-2', type: 'payment.created', data: '{}'),
    );
    await tester.pump();
    expect(state.ops!.paymentCount, 3);
    state.dispose();
  });
  testWidgets('중단·dispose 후에는 조회나 재연결을 하지 않는다', (tester) async {
    final repo = LiveFake();
    final state = BoothLiveState(repo, 23);
    addTearDown(repo.close);
    state.setActive(true);
    await tester.pump();
    state.setActive(false);
    await tester.pump();
    final count = repo.reads;
    await tester.pump(const Duration(seconds: 30));
    expect(repo.reads, count);
    expect(repo.streams.last.hasListener, isFalse);
    state.setActive(true);
    await tester.pump();
    expect(repo.reads, count + 1);
    state.dispose();
    await tester.pump(const Duration(seconds: 30));
    expect(repo.reads, count + 1);
  });
  testWidgets('권한이 사라지면 주기 조회·재연결을 멈춘다', (tester) async {
    final repo = LiveFake()
      ..read = () => Future.error(
        const ApiException(
          statusCode: 403,
          code: 'FORBIDDEN',
          message: '권한 없음',
        ),
      );
    final state = BoothLiveState(repo, 23);
    addTearDown(repo.close);
    state.setActive(true);
    await tester.pump();
    expect(state.blocked, isTrue);
    expect(state.active, isFalse);
    await tester.pump(const Duration(minutes: 1));
    expect(repo.reads, 1);
    state.dispose();
  });
  testWidgets('재개 후 새 조회가 끝나면 이전 연결의 늦은 응답을 무시한다', (tester) async {
    final old = Completer<BoothOps>();
    var calls = 0;
    final repo = LiveFake()
      ..read = () => ++calls == 1
          ? old.future
          : Future.value(BoothOps.fromJson(boothOpsJson(23, paused: true)));
    final state = BoothLiveState(repo, 23);
    addTearDown(repo.close);
    state.setActive(true);
    await tester.pump();
    state.setActive(false);
    state.setActive(true);
    await tester.pump();
    expect(state.ops!.orderingPaused, isTrue);
    old.complete(BoothOps.fromJson(boothOpsJson(23)));
    await tester.pump();
    expect(state.ops!.orderingPaused, isTrue);
    state.dispose();
  });
  testWidgets('주문 정지 저장 전 시작한 GET은 PATCH 응답을 덮어쓰지 않는다', (tester) async {
    final old = Completer<BoothOps>();
    var calls = 0;
    final repo = LiveFake()
      ..read = () => ++calls == 1
          ? old.future
          : Future.value(BoothOps.fromJson(boothOpsJson(23, paused: true)));
    final state = BoothLiveState(repo, 23);
    addTearDown(repo.close);
    state.setActive(true);
    await tester.pump();
    await state.changeOrdering(true);
    expect(state.ops!.orderingPaused, isTrue);
    old.complete(BoothOps.fromJson(boothOpsJson(23)));
    await tester.pump();
    expect(state.ops!.orderingPaused, isTrue);
    expect(repo.reads, 2);
    state.dispose();
  });
}
