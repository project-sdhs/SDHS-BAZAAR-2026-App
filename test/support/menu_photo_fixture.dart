import 'package:bazaar_app/data/models/menu_draft.dart';
import 'package:flutter/services.dart';

Future<MenuPhoto> menuTestPhoto() async {
  final data = await rootBundle.load('assets/images/credit_coin.png');
  return MenuPhoto(
    name: 'menu.png',
    bytes: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
  );
}
