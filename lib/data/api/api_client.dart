import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'server_event.dart';

/// 서버와 통신하는 기본 클라이언트.
///
/// 서버 주소는 실행할 때 `--dart-define` 으로 바꿀 수 있습니다.
/// ```
/// flutter run --dart-define=API_BASE_URL=http://192.168.0.10:3000
/// ```
/// 값을 안 주면 `http://localhost:3000` 을 씁니다.
///
/// 화면에서 직접 쓰지 말고 `data/repositories` 의 저장소 클래스에서 씁니다.
class ApiClient {
  ApiClient({
    http.Client? httpClient,
    String? baseUrl,
    this.timeout = defaultTimeout,
  }) : _http = httpClient ?? http.Client(),
       baseUrl = _trimTrailingSlash(baseUrl ?? defaultBaseUrl);

  /// `--dart-define=API_BASE_URL=...` 로 넘긴 값 (없으면 localhost)
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );

  /// 응답을 기다리는 최대 시간. 넘으면 [ApiTimeoutException] 을 던집니다.
  static const Duration defaultTimeout = Duration(seconds: 15);

  final http.Client _http;
  final _eventClosers = <Future<void> Function()>{};
  bool _closed = false;
  final String baseUrl;
  final Duration timeout;

  static const Map<String, String> _jsonHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  /// `baseUrl` 뒤에 [path] 를 붙인 주소를 만듭니다. 예: `uri('/health')`
  Uri uri(String path, [Map<String, String>? query]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final result = Uri.parse('$baseUrl$normalizedPath');
    return query == null ? result : result.replace(queryParameters: query);
  }

  /// GET 요청을 보내고 JSON 응답을 돌려줍니다.
  ///
  /// [headers] 는 기본 헤더에 덧붙입니다 (같은 이름이면 덮어씀).
  Future<Object?> getJson(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async => (await getResponse(path, query: query, headers: headers)).body;

  /// POST 요청을 보내고 JSON 응답을 돌려줍니다.
  ///
  /// [headers] 는 기본 헤더에 덧붙입니다. 예: `{'Idempotency-Key': key}`
  Future<Object?> postJson(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) async => (await postResponse(path, body: body, headers: headers)).body;

  /// 운영 메뉴 등의 부분 수정 요청. POST와 같은 오류/시간 초과 처리를 사용합니다.
  Future<Object?> patchJson(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) async => (await _send(
    () => _http.patch(
      uri(path),
      headers: _headers(headers),
      body: body == null ? null : jsonEncode(body),
    ),
  )).body;

  /// [getJson] 과 같지만 상태 코드도 함께 돌려줍니다.
  Future<ApiResponse> getResponse(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) => _send(() => _http.get(uri(path, query), headers: _headers(headers)));

  /// [postJson] 과 같지만 상태 코드도 함께 돌려줍니다 (예: 201 새로 만듦 / 200 이미 있음).
  Future<ApiResponse> postResponse(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) => _send(
    () => _http.post(
      uri(path),
      headers: _headers(headers),
      body: body == null ? null : jsonEncode(body),
    ),
  );

  /// JSON과 동일한 오류·시간 초과 처리를 적용하는 단일 파일 업로드입니다.
  Future<Object?> postFileJson(
    String path, {
    required String filename,
    required List<int> bytes,
    Map<String, String>? headers,
  }) async => (await _send(() async {
    final request = http.MultipartRequest('POST', uri(path));
    final uploadHeaders = _headers(headers)
      ..removeWhere((key, _) => key.toLowerCase() == 'content-type');
    // boundary를 포함하는 multipart Content-Type은 http 패키지가 설정합니다.
    request.headers.addAll(uploadHeaders);
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: filename),
    );
    return http.Response.fromStream(await _http.send(request));
  })).body;

  /// 헤더 수신 시간과 스트림의 유휴 시간을 따로 제한합니다. 취소 시 요청도 중단합니다.
  Stream<ServerEvent> eventStream(
    String path, {
    String? lastEventId,
    Map<String, String>? headers,
    Duration idleTimeout = const Duration(seconds: 60),
  }) {
    late StreamController<ServerEvent> controller;
    final abort = Completer<void>();
    StreamSubscription<ServerEvent>? subscription;
    var stopped = false;
    Future<void> stop() async {
      if (stopped) return;
      stopped = true;
      if (!abort.isCompleted) abort.complete();
      _eventClosers.remove(stop);
      if (!controller.isClosed) unawaited(controller.close());
      await subscription?.cancel();
    }

    void fail(Object error, StackTrace stack) {
      if (stopped) return;
      final Object failure = error is TimeoutException
          ? ApiTimeoutException(error.duration ?? timeout)
          : error is http.ClientException
          ? ApiNetworkException(error.message)
          : error;
      controller.addError(failure, stack);
      unawaited(stop());
    }

    Future<void> open() async {
      if (_closed) {
        unawaited(stop());
        return;
      }
      _eventClosers.add(stop);
      try {
        final request = http.AbortableRequest(
          'GET',
          uri(path),
          abortTrigger: abort.future,
        );
        request.headers.addAll(
          _headers({
            ...?headers,
            'Accept': 'text/event-stream',
            if (lastEventId != null && lastEventId.isNotEmpty)
              'Last-Event-ID': lastEventId,
          }),
        );
        request.headers.removeWhere(
          (key, _) => key.toLowerCase() == 'content-type',
        );
        final response = await _http.send(request).timeout(timeout);
        if (stopped) return;
        if (response.statusCode < 200 || response.statusCode >= 300) {
          _decode(await http.Response.fromStream(response).timeout(timeout));
        }
        final type =
            response.headers['content-type'] ??
            response.headers['Content-Type'] ??
            '';
        if (type.split(';').first.trim().toLowerCase() != 'text/event-stream') {
          throw const FormatException('실시간 응답이 text/event-stream이 아니에요');
        }
        subscription = response.stream
            .timeout(idleTimeout)
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .transform(const ServerEventDecoder())
            .listen(
              (event) {
                if (!stopped) controller.add(event);
              },
              onError: fail,
              onDone: () => unawaited(stop()),
              cancelOnError: true,
            );
      } catch (error, stack) {
        fail(error, stack);
      }
    }

    controller = StreamController<ServerEvent>(
      onListen: () => unawaited(open()),
      onCancel: stop,
    );
    return controller.stream;
  }

  void close() {
    if (_closed) return;
    _closed = true;
    for (final stop in _eventClosers.toList()) {
      unawaited(stop());
    }
    _http.close();
  }

  Map<String, String> _headers(Map<String, String>? extra) => {
    ..._jsonHeaders,
    // TODO(auth): 로그인을 붙이면 여기서 `Authorization: Bearer <Access 토큰>` 을 넣습니다.
    ...?extra,
  };

  Future<ApiResponse> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(timeout);
    } on TimeoutException {
      throw ApiTimeoutException(timeout);
    } on http.ClientException catch (error) {
      // 연결 실패 · 끊김. 서버가 요청을 받았는지는 알 수 없습니다.
      throw ApiNetworkException(error.message);
    }
    return ApiResponse(response.statusCode, _decode(response));
  }

  Object? _decode(http.Response response) {
    final ok = response.statusCode >= 200 && response.statusCode < 300;
    final text = utf8.decode(response.bodyBytes);

    Object? json;
    try {
      json = text.isEmpty ? null : jsonDecode(text);
    } on FormatException {
      // JSON 이 아닌 응답 (예: 프록시의 HTML 에러 페이지)
      throw ApiException(
        statusCode: response.statusCode,
        code: ok ? 'INVALID_RESPONSE' : 'UNKNOWN',
        message: '서버 응답을 읽을 수 없어요.',
        retryAfter: _retryAfter(response),
      );
    }

    if (ok) return json;

    // 서버 에러 형식: { "code": "...", "message": "...", "fields"?: {...}, ...추가 필드 }
    final error = json is Map<String, dynamic>
        ? json
        : const <String, dynamic>{};
    final fields = error['fields'];
    throw ApiException(
      statusCode: response.statusCode,
      code: error['code'] as String? ?? 'UNKNOWN',
      message: error['message'] as String? ?? '요청에 실패했어요.',
      fields: fields is Map
          ? {
              for (final MapEntry(:key, :value) in fields.entries)
                '$key': '$value',
            }
          : const {},
      details: error,
      retryAfter: _retryAfter(response),
    );
  }

  /// `Retry-After: <초>` 헤더 (429). 없거나 숫자가 아니면 null.
  static Duration? _retryAfter(http.Response response) {
    final seconds = int.tryParse(response.headers['retry-after'] ?? '');
    return seconds == null ? null : Duration(seconds: seconds);
  }

  static String _trimTrailingSlash(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}

/// 상태 코드와 JSON 본문.
class ApiResponse {
  const ApiResponse(this.statusCode, this.body);

  final int statusCode;
  final Object? body;
}

/// 서버가 2xx 가 아닌 응답을 줬을 때 던지는 예외.
class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.fields = const {},
    this.details = const {},
    this.retryAfter,
  });

  final int statusCode;
  final String code;
  final String message;

  /// 필드별 이유 (주로 `VALIDATION_FAILED`). 예: `{'amount': '1,000 이상이어야 해요'}`
  final Map<String, String> fields;

  /// 에러 본문 전체. 일부 409 의 추가 필드(`balance`, `pausedAt` …)를 여기서 읽습니다.
  final Map<String, Object?> details;

  /// `Retry-After` 헤더 (429 `RATE_LIMITED`)
  final Duration? retryAfter;

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

/// 서버 응답을 받지 못했을 때 (연결 실패 · 끊김 · 시간 초과).
///
/// 서버가 요청을 처리했는지 알 수 없으므로, 돈이 오가는 요청은 같은 `Idempotency-Key` 로 다시 보냅니다.
class ApiNetworkException implements Exception {
  const ApiNetworkException([this.message = '서버에 연결하지 못했어요.']);

  final String message;

  @override
  String toString() => 'ApiNetworkException: $message';
}

/// [ApiClient.timeout] 안에 응답이 오지 않았을 때.
class ApiTimeoutException extends ApiNetworkException {
  const ApiTimeoutException(this.timeout) : super('서버 응답이 늦어요.');

  final Duration timeout;

  @override
  String toString() => 'ApiTimeoutException(${timeout.inSeconds}s)';
}
