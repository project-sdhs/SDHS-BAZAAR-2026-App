import 'package:flutter_test/flutter_test.dart';
import 'package:indoor_map/indoor_map.dart';

void main() {
  test('unmounted controller rejects commands explicitly', () async {
    final controller = IndoorMapController();
    await expectLater(controller.focus('room-201'), throwsStateError);
    await expectLater(controller.zoom(2), throwsStateError);
    await expectLater(controller.reset(), throwsStateError);
    await expectLater(controller.setPartition(true), throwsStateError);
    await expectLater(controller.setAppearance(), throwsStateError);
  });
}
