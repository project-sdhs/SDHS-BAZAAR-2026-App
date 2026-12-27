import 'dart:typed_data';

/// 저장 전 메뉴 입력 값. 서버 Menu와 구분하여 선택한 사진도 함께 전달합니다.
class MenuDraft {
  const MenuDraft({
    required this.name,
    required this.price,
    required this.onSale,
    this.description,
    this.photo,
  });
  final String name;
  final int price;
  final bool onSale;
  final String? description;
  final MenuPhoto? photo;

  Map<String, Object?> toJson() => {
    'name': name,
    'description': description,
    'price': price,
    'onSale': onSale,
  };
}

class MenuPhoto {
  MenuPhoto({required this.name, required Uint8List bytes})
    : bytes = Uint8List.fromList(bytes) {
    if (bytes.isEmpty || bytes.length > maxBytes) {
      throw const FormatException('사진은 5MB 이하로 선택해 주세요.');
    }
    final extension = name.split('.').last.toLowerCase();
    final jpeg =
        bytes.length >= 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255;
    final png =
        bytes.length >= 8 &&
        bytes.take(8).join(',') == '137,80,78,71,13,10,26,10';
    final webp =
        bytes.length >= 12 &&
        String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
        String.fromCharCodes(bytes.skip(8).take(4)) == 'WEBP';
    if (!((extension == 'jpg' || extension == 'jpeg') && jpeg ||
        extension == 'png' && png ||
        extension == 'webp' && webp)) {
      throw const FormatException('jpg · png · webp 사진을 선택해 주세요.');
    }
  }
  static const maxBytes = 5 * 1024 * 1024;
  final String name;
  final Uint8List bytes;
}

/// 여러 단계의 메뉴 저장에서 사용자가 확인하고 다시 시도할 수 있는 오류입니다.
class MenuSaveException implements Exception {
  const MenuSaveException(this.message, {this.cause});
  final String message;
  final Object? cause;
  @override
  String toString() => message;
}
