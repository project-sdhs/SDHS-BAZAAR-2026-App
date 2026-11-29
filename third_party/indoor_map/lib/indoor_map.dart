import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'room_markers.dart';
export 'room_markers.dart';

/// One controller per mounted widget. Methods are available after onReady.
class IndoorMapController {
  MethodChannel? _channel;
  void _bind(MethodChannel channel) {
    if (_channel != null) throw StateError('Controller is already attached');
    _channel = channel;
  }

  void _unbind() {
    _channel = null;
  }

  Future<Object?> command(Map<String, Object?> command) async {
    final channel = _channel;
    if (channel == null) throw StateError('Map is not ready');
    final reply =
        await channel.invokeMethod<String>('command', jsonEncode(command));
    final decoded = jsonDecode(reply!) as Map<String, dynamic>;
    if (decoded['ok'] != true) throw StateError(decoded['error'] as String);
    return decoded['value'];
  }

  Future<Object?> load(String mapJson) =>
      command({'type': 'load', 'map': jsonDecode(mapJson)});
  Future<Object?> focus(String id) => command({'type': 'focus', 'id': id});

  /// Highlight the room and its floor without moving the camera. Emits onSpaceClick.
  Future<Object?> select(String id) => command({'type': 'select', 'id': id});
  Future<Object?> showFloor(String id) => command({'type': 'floor', 'id': id});
  Future<Object?> zoom(double factor) =>
      command({'type': 'zoom', 'factor': factor});
  Future<Object?> reset() => command({'type': 'reset'});
  Future<Object?> overview() => command({'type': 'overview'});

  /// Isolate the active floor without changing selection or camera. Overview exits this mode.
  Future<Object?> setPartition(bool enabled) =>
      command({'type': 'partition', 'enabled': enabled});
  Future<Object?> setAppearance(
          {double fillAlpha = 0.45, bool labels = true}) =>
      command(
          {'type': 'appearance', 'fill_alpha': fillAlpha, 'labels': labels});

  /// Angles in degrees. Orbit is relative; setView is absolute and fits the building.
  Future<Object?> orbit(double yaw, double pitch) =>
      command({'type': 'orbit', 'yaw': yaw, 'pitch': pitch});
  Future<Object?> setView(double yaw, double pitch) =>
      command({'type': 'view', 'yaw': yaw, 'pitch': pitch});
  Future<Object?> pan(double dx, double dy) =>
      command({'type': 'pan', 'dx': dx, 'dy': dy});
}

/// Map only, including space labels: controls, search and accessibility UI belong in [overlayBuilder].
class IndoorMap extends StatefulWidget {
  const IndoorMap(
      {super.key,
      required this.mapJson,
      required this.controller,
      this.onSpaceClick,
      this.onError,
      this.onReady,
      this.roomMarkerBuilder,
      this.roomMarkerScope = RoomMarkerScope.activeFloor,
      this.overlayBuilder});
  final String mapJson;
  final IndoorMapController controller;
  final ValueChanged<String?>? onSpaceClick;
  final ValueChanged<String>? onError;
  final VoidCallback? onReady;
  final WidgetBuilder? overlayBuilder;
  final RoomMarkerBuilder? roomMarkerBuilder;
  final RoomMarkerScope roomMarkerScope;
  @override
  State<IndoorMap> createState() => _IndoorMapState();
}

class _IndoorMapState extends State<IndoorMap> {
  MethodChannel? _channel;
  int _loadVersion = 0;
  int _markerSubscription = 0;
  bool _loaded = false;
  RoomMarkerFrame? _markers;

  Future<void> _configureMarkers() async {
    final channel = _channel;
    if (channel == null) return;
    final subscription = ++_markerSubscription;
    _markers = null;
    try {
      await channel.invokeMethod<void>('setRoomMarkerScope', {
        'scope': _loaded && widget.roomMarkerBuilder != null
            ? widget.roomMarkerScope.wireName
            : null,
        'subscription': subscription,
      });
    } catch (error) {
      if (mounted && subscription == _markerSubscription) {
        widget.onError?.call(error.toString());
      }
    }
  }

  Future<void> _load() async {
    final version = ++_loadVersion;
    _loaded = false;
    try {
      await _configureMarkers();
      if (!mounted || version != _loadVersion) return;
      await widget.controller.load(widget.mapJson);
      await _channel!
          .invokeMethod<void>('waitUntilReady')
          .timeout(const Duration(seconds: 20));
      if (mounted && version == _loadVersion) {
        _loaded = true;
        await _configureMarkers();
        if (mounted && version == _loadVersion) widget.onReady?.call();
      }
    } catch (e) {
      if (mounted && version == _loadVersion) {
        widget.onError?.call(e.toString());
      }
    }
  }

  Future<void> _created(int id) async {
    if (!mounted) return;
    final channel = MethodChannel('indoor_map/$id');
    _channel = channel;
    widget.controller._bind(channel);
    channel.setMethodCallHandler((call) async {
      if (!mounted) return;
      if (call.method == 'roomMarkers' &&
          _loaded &&
          widget.roomMarkerBuilder != null) {
        try {
          final event = call.arguments as Map;
          if (event['subscription'] != _markerSubscription) return;
          final frame = RoomMarkerFrame.fromJson(
              jsonDecode(event['frame'] as String) as Map<String, dynamic>);
          setState(() => _markers = frame);
        } catch (error) {
          widget.onError?.call(error.toString());
        }
      }
      if (call.method == 'spaceClick') {
        widget.onSpaceClick?.call(call.arguments as String?);
      }
      if (call.method == 'error') {
        widget.onError?.call(call.arguments as String);
      }
    });
    await _load();
  }

  @override
  void didUpdateWidget(covariant IndoorMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller && _channel != null) {
      oldWidget.controller._unbind();
      widget.controller._bind(_channel!);
      _load();
    } else if (oldWidget.mapJson != widget.mapJson && _channel != null) {
      _load();
    } else if (oldWidget.roomMarkerScope != widget.roomMarkerScope ||
        (oldWidget.roomMarkerBuilder == null) !=
            (widget.roomMarkerBuilder == null)) {
      _configureMarkers();
    }
  }

  @override
  void dispose() {
    _loadVersion++;
    _markerSubscription++;
    _channel?.setMethodCallHandler(null);
    if (_channel != null) widget.controller._unbind();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gestures = <Factory<OneSequenceGestureRecognizer>>{
      Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
    };
    final Widget map;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      // wgpu owns a TextureView producer. Keep it in the real Android view
      // hierarchy; texture-layer composition can lose nested GPU content.
      map = PlatformViewLink(
        viewType: 'indoor_map/view',
        surfaceFactory: (context, controller) => AndroidViewSurface(
          controller: controller as AndroidViewController,
          gestureRecognizers: gestures,
          hitTestBehavior: PlatformViewHitTestBehavior.opaque,
        ),
        onCreatePlatformView: (params) {
          final view = PlatformViewsService.initExpensiveAndroidView(
            id: params.id,
            viewType: 'indoor_map/view',
            layoutDirection: TextDirection.ltr,
            onFocus: () => params.onFocusChanged(true),
          );
          view.addOnPlatformViewCreatedListener(params.onPlatformViewCreated);
          view.addOnPlatformViewCreatedListener(_created);
          view.create();
          return view;
        },
      );
    } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      map = UiKitView(
          viewType: 'indoor_map/view',
          onPlatformViewCreated: _created,
          layoutDirection: TextDirection.ltr,
          gestureRecognizers: gestures);
    } else {
      throw UnsupportedError(
          'This adapter currently supports Android and iOS only');
    }
    return LayoutBuilder(builder: (context, constraints) {
      final rooms = widget.roomMarkerBuilder == null
          ? <RoomMarker>[]
          : _markers?.project(constraints.biggest) ?? <RoomMarker>[];
      return ClipRect(
          child: Stack(fit: StackFit.expand, children: [
        map,
        for (final room in rooms)
          if (widget.roomMarkerBuilder!(
                  context,
                  room,
                  RoomMarkerActions(
                      select: () => widget.controller.select(room.id),
                      focus: () => widget.controller.focus(room.id)))
              case final Widget marker)
            CustomSingleChildLayout(
                key: ValueKey('room-marker-${room.id}'),
                delegate: RoomMarkerLayout(Offset(room.x, room.y)),
                child: marker),
        if (widget.overlayBuilder != null) widget.overlayBuilder!(context),
      ]));
    });
  }
}
