import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indoor_map/indoor_map.dart';

Map<String, Object?> marker(String id,
        {bool selected = false, bool onScreen = true, double depth = .5}) =>
    {
      'id': id,
      'label': id,
      'floor': '2F',
      'kind': 'room',
      'selected': selected,
      'active_floor': true,
      'on_screen': onScreen,
      'x': 300,
      'y': 300,
      'depth': depth,
      'world_position': [1, 2.4, 3],
    };
Map<String, Object?> frame(List<Map<String, Object?>> items) => {
      'coordinate_space': 'physical_pixels',
      'width': 1200,
      'height': 1200,
      'revision': 7,
      'items': items,
    };

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  test('projection, clipping, selected ordering and empty viewport', () {
    final snapshot = RoomMarkerFrame.fromJson(frame([
      marker('selected', selected: true),
      marker('near', depth: .1),
      marker('far', depth: .9),
      marker('hidden', onScreen: false),
    ]));
    final rooms = snapshot.project(const Size(400, 400));
    expect(rooms.map((r) => r.id), ['far', 'near', 'selected']);
    expect(rooms.first.x, 100);
    expect(rooms.first.y, 100);
    expect(rooms.first.worldPosition, [1, 2.4, 3]);
    expect(snapshot.project(const Size(800, 400)).first.x, 200);
    expect(snapshot.project(Size.zero), isEmpty);
    expect(() => RoomMarkerFrame.fromJson({...frame([]), 'width': 0}),
        throwsFormatException);
  });

  testWidgets(
      'whole custom Widget, coordinates, actions, null, scope, stale events and disposal',
      (tester) async {
    final controller = IndoorMapController();
    final channels = <MethodChannel>[];
    final commands = <Map>[];
    final subscriptions = <Map>[];
    final platformCalls = <String>[];
    MethodChannel? native;
    final messenger = binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views,
        (call) async {
      platformCalls.add(call.method);
      if (call.method == 'create') {
        native = MethodChannel('indoor_map/${(call.arguments as Map)['id']}');
        channels.add(native!);
        messenger.setMockMethodCallHandler(native!, (call) async {
          if (call.method == 'setRoomMarkerScope') {
            subscriptions.add(call.arguments as Map);
          }
          if (call.method == 'command') {
            commands.add(jsonDecode(call.arguments as String) as Map);
            return jsonEncode({
              'ok': true,
              'value': {'type': 'state'}
            });
          }
          return null;
        });
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      for (final channel in channels) {
        messenger.setMockMethodCallHandler(channel, null);
      }
    });
    Future<void> emit(String method, Object? arguments) async {
      await messenger.handlePlatformMessage(
          native!.name,
          const StandardMethodCodec()
              .encodeMethodCall(MethodCall(method, arguments)),
          (_) {});
      await tester.pump();
    }

    Future<void> sendFrame({int? subscription}) => emit('roomMarkers', {
          'subscription': subscription ?? subscriptions.last['subscription'],
          'frame': jsonEncode(frame([marker('203'), marker('hide')])),
        });
    var enabled = true, ready = false;
    var scope = RoomMarkerScope.activeFloor;
    var prefix = 'Custom';
    var json = '{"floors":[]}';
    String? clicked;
    final errors = <String>[];
    late StateSetter rebuild;
    await tester.pumpWidget(
        MaterialApp(home: StatefulBuilder(builder: (context, setState) {
      rebuild = setState;
      return Center(
          child: SizedBox(
              width: 400,
              height: 400,
              child: IndoorMap(
                mapJson: json,
                controller: controller,
                onReady: () => ready = true,
                onSpaceClick: (id) => clicked = id,
                onError: errors.add,
                roomMarkerScope: scope,
                roomMarkerBuilder: enabled
                    ? (context, room, actions) {
                        if (room.id == 'hide') return null;
                        return SizedBox(
                            key: const ValueKey('custom-ui'),
                            width: 80,
                            height: 30,
                            child: TextButton(
                                onPressed: actions.select,
                                child: Text('$prefix ${room.label}')));
                      }
                    : null,
              )));
    })));
    await tester.pumpAndSettle();
    expect(ready, isTrue);
    expect(subscriptions.last['scope'], 'active_floor');
    await sendFrame();
    expect(find.text('Custom 203'), findsOneWidget);
    expect(find.byKey(const ValueKey('room-marker-hide')), findsNothing);
    final origin = tester.getTopLeft(find.byType(IndoorMap));
    final rect = tester.getRect(find.byKey(const ValueKey('custom-ui')));
    expect(rect.bottomCenter, origin + const Offset(100, 100));
    await tester.tap(find.text('Custom 203'));
    await tester.pumpAndSettle();
    expect(commands.last, {'type': 'select', 'id': '203'});
    await emit('spaceClick', '203');
    expect(clicked, '203');

    final callsBefore = subscriptions.length;
    rebuild(() => prefix = 'Changed');
    await tester.pumpAndSettle();
    expect(find.text('Changed 203'), findsOneWidget);
    expect(subscriptions.length,
        callsBefore); // UI-only update does not reconfigure/reload native.
    final oldSubscription = subscriptions.last['subscription'] as int;
    rebuild(() => scope = RoomMarkerScope.rendered);
    await tester.pumpAndSettle();
    expect(subscriptions.last['scope'], 'rendered');
    await sendFrame(subscription: oldSubscription);
    expect(find.text('Changed 203'), findsNothing);
    await sendFrame();
    expect(find.text('Changed 203'), findsOneWidget);

    rebuild(() => enabled = false);
    await tester.pumpAndSettle();
    expect(subscriptions.last['scope'], isNull);
    await sendFrame();
    expect(find.byKey(const ValueKey('custom-ui')), findsNothing);
    rebuild(() {
      enabled = true;
      json = '{"floors":[],"schema_version":1}';
    });
    await tester.pumpAndSettle();
    await sendFrame(subscription: oldSubscription);
    expect(find.byKey(const ValueKey('custom-ui')), findsNothing);
    await sendFrame();
    expect(find.byKey(const ValueKey('custom-ui')), findsOneWidget);
    expect(platformCalls.where((c) => c == 'create').length, 1);
    expect(errors, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await expectLater(controller.focus('203'), throwsStateError);
    expect(platformCalls, contains('dispose'));
  });
}
