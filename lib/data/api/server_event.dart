import 'dart:async';

/// 데이터 없는 id/retry 프레임도 보존하여 재연결 커서를 갱신합니다.
class ServerEvent {
  const ServerEvent({this.id, this.type, this.data, this.retry});
  final String? id;
  final String? type;
  final String? data;
  final Duration? retry;
}

class ServerEventDecoder extends StreamTransformerBase<String, ServerEvent> {
  const ServerEventDecoder();
  @override
  Stream<ServerEvent> bind(Stream<String> stream) async* {
    String? id;
    String? type;
    Duration? retry;
    final data = <String>[];
    var first = true;
    await for (var line in stream) {
      if (first) {
        line = line.replaceFirst(RegExp(r'^\uFEFF'), '');
        first = false;
      }
      if (line.isEmpty) {
        if (id != null || retry != null || data.isNotEmpty) {
          yield ServerEvent(
            id: id,
            type: type ?? 'message',
            data: data.isEmpty ? null : data.join('\n'),
            retry: retry,
          );
        }
        id = null;
        type = null;
        retry = null;
        data.clear();
        continue;
      }
      if (line.startsWith(':')) continue;
      final colon = line.indexOf(':');
      final field = colon < 0 ? line : line.substring(0, colon);
      var value = colon < 0 ? '' : line.substring(colon + 1);
      if (value.startsWith(' ')) value = value.substring(1);
      switch (field) {
        case 'id':
          if (!value.contains('\u0000')) id = value;
        case 'event':
          type = value.isEmpty ? 'message' : value;
        case 'data':
          data.add(value);
        case 'retry':
          final milliseconds = RegExp(r'^\d+$').hasMatch(value)
              ? int.tryParse(value)
              : null;
          if (milliseconds != null && milliseconds <= 60000) {
            retry = Duration(milliseconds: milliseconds);
          }
      }
    }
    // 빈 줄로 끝나지 않은 마지막 프레임은 불완전하므로 적용하지 않습니다.
  }
}
