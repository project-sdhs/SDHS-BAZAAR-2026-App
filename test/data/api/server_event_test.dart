import 'dart:async';
import 'dart:convert';

import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/api/server_event.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('분할 UTF-8·CRLF·여러 data·id 전용·재시도·ping·미완성 프레임을 처리한다', () async {
    final bytes = utf8.encode(
      '\uFEFFretry: 3000\r\n\r\nid: boot-2\r\n\r\n: ping\r\n\r\n'
      'id: boot-3\revent: payment.created\rdata: 한글 메뉴\rdata: 두 번째 줄\r\r'
      'id: unfinished\ndata: 완성되지 않음',
    );
    final chunks = [
      for (var i = 0; i < bytes.length; i += 2)
        bytes.sublist(i, (i + 2).clamp(0, bytes.length)),
    ];
    final events = await Stream<List<int>>.fromIterable(chunks)
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .transform(const ServerEventDecoder())
        .toList();
    expect(events.length, 3);
    expect(events[0].retry, const Duration(seconds: 3));
    expect(events[1].id, 'boot-2');
    expect(events[1].data, isNull);
    expect(events[2].type, 'payment.created');
    expect(events[2].id, 'boot-3');
    expect(events[2].data, '한글 메뉴\n두 번째 줄');
  });
  test('빈 ID 초기화와 잘못된 retry·NUL ID를 구분한다', () async {
    final result = await Stream.fromIterable([
      'id:',
      '',
      'retry: -1',
      'id: bad\u0000id',
      'data: valid',
      '',
    ]).transform(const ServerEventDecoder()).toList();
    expect(result[0].id, '');
    expect(result[1].id, isNull);
    expect(result[1].retry, isNull);
    expect(result[1].data, 'valid');
  });

  test('인증 헤더·Last-Event-ID와 SSE Accept를 보내며 완료 시 연결을 정리한다', () async {
    final body = StreamController<List<int>>();
    final opened = Completer<void>();
    var aborted = false;
    final api = ApiClient(
      baseUrl: 'http://test',
      httpClient: MockClient.streaming((request, _) async {
        expect(request.url.path, '/booths/23/payments/stream');
        expect(request.headers['accept'], 'text/event-stream');
        expect(request.headers['last-event-id'], 'boot-3');
        expect(request.headers['authorization'], 'Bearer test');
        expect(
          request.headers.keys.any(
            (key) => key.toLowerCase() == 'content-type',
          ),
          isFalse,
        );
        expect(request, isA<http.Abortable>());
        (request as http.Abortable).abortTrigger!.then((_) => aborted = true);
        opened.complete();
        return http.StreamedResponse(
          body.stream,
          200,
          headers: {'content-type': 'text/event-stream; charset=utf-8'},
        );
      }),
    );
    addTearDown(api.close);
    final result = api
        .eventStream(
          '/booths/23/payments/stream',
          lastEventId: 'boot-3',
          headers: {'Authorization': 'Bearer test'},
        )
        .toList();
    await opened.future;
    body.add(utf8.encode('id: boot-4\nevent: payment.created\ndata: {}\n\n'));
    await body.close();
    expect((await result).single.id, 'boot-4');
    await Future<void>.delayed(Duration.zero);
    expect(aborted, isTrue);
  });

  test('헤더를 기다리는 중 구독을 취소해도 요청을 즉시 중단한다', () async {
    final headers = Completer<http.StreamedResponse>();
    final opened = Completer<void>();
    var aborted = false;
    final errors = <Object>[];
    final api = ApiClient(
      httpClient: MockClient.streaming((request, _) {
        (request as http.Abortable).abortTrigger!.then((_) {
          aborted = true;
          headers.completeError(http.RequestAbortedException(request.url));
        });
        opened.complete();
        return headers.future;
      }),
    );
    addTearDown(api.close);
    final subscription = api
        .eventStream('/stream')
        .listen((_) {}, onError: errors.add);
    await opened.future;
    await subscription.cancel();
    await Future<void>.delayed(Duration.zero);
    expect(aborted, isTrue);
    expect(errors, isEmpty);
  });

  test('본문은 JSON 요청 시간 제한보다 오래 유지되고 idle 제한만 적용한다', () async {
    final body = StreamController<List<int>>();
    final api = ApiClient(
      timeout: const Duration(milliseconds: 10),
      httpClient: MockClient.streaming(
        (_, _) async => http.StreamedResponse(
          body.stream,
          200,
          headers: {'content-type': 'text/event-stream'},
        ),
      ),
    );
    addTearDown(api.close);
    final result = api
        .eventStream('/stream', idleTimeout: const Duration(seconds: 2))
        .toList();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    body.add(utf8.encode('id: boot-1\n\n'));
    await body.close();
    expect((await result).single.id, 'boot-1');
  });

  test('유휴 연결은 시간 초과 오류를 보내고 중단한다', () async {
    final body = StreamController<List<int>>();
    final api = ApiClient(
      httpClient: MockClient.streaming(
        (_, _) async => http.StreamedResponse(
          body.stream,
          200,
          headers: {'content-type': 'text/event-stream'},
        ),
      ),
    );
    addTearDown(api.close);
    await expectLater(
      api
          .eventStream('/stream', idleTimeout: const Duration(milliseconds: 10))
          .toList(),
      throwsA(isA<ApiTimeoutException>()),
    );
    await body.close();
  });
  for (final status in [401, 403, 503]) {
    test('SSE HTTP $status도 공통 API 오류로 전달한다', () async {
      final api = ApiClient(
        httpClient: MockClient.streaming(
          (_, _) async => http.StreamedResponse(
            Stream.value(utf8.encode('{"code":"TEST","message":"실시간 오류"}')),
            status,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      );
      addTearDown(api.close);
      await expectLater(
        api.eventStream('/stream').toList(),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'status', status),
        ),
      );
    });
  }
}
