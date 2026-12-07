import 'package:flutter/widgets.dart';

enum RoomMarkerScope {
  activeFloor('active_floor'),
  rendered('rendered');

  const RoomMarkerScope(this.wireName);
  final String wireName;
}

/// Host coordinates are logical pixels relative to the map's top-left.
/// The anchor lies inside the room's roof polygon, not necessarily its center.
@immutable
class RoomMarker {
  const RoomMarker(
      {required this.id,
      required this.label,
      required this.floor,
      required this.selected,
      required this.activeFloor,
      required this.x,
      required this.y,
      required this.depth,
      required this.worldPosition});
  final String id, label, floor;
  final bool selected, activeFloor;
  final double x, y, depth;
  final List<double> worldPosition;
}

class RoomMarkerActions {
  const RoomMarkerActions({required this.select, required this.focus});
  final Future<Object?> Function() select;
  final Future<Object?> Function() focus;
}

/// Return the whole marker (including its tail), or null to hide this room.
typedef RoomMarkerBuilder = Widget? Function(
    BuildContext context, RoomMarker room, RoomMarkerActions actions);

/// A physical-pixel snapshot received after a native render frame.
class RoomMarkerFrame {
  RoomMarkerFrame.fromJson(Map<String, dynamic> json)
      : width = (json['width'] as num).toDouble(),
        height = (json['height'] as num).toDouble(),
        revision = json['revision'] as int,
        _items = List<Map<String, dynamic>>.from(json['items'] as List) {
    if (json['coordinate_space'] != 'physical_pixels' ||
        width <= 0 ||
        height <= 0 ||
        !width.isFinite ||
        !height.isFinite) {
      throw const FormatException('Invalid room marker viewport');
    }
  }
  final double width, height;
  final int revision;
  final List<Map<String, dynamic>> _items;

  /// Far markers first, selected marker last. No occlusion/collision detection.
  List<RoomMarker> project(Size viewport) {
    if (viewport.isEmpty || !viewport.isFinite) return const [];
    final items = <RoomMarker>[];
    for (final item in _items) {
      if (item['kind'] != 'room' || item['on_screen'] != true) continue;
      final x = (item['x'] as num).toDouble() / width * viewport.width;
      final y = (item['y'] as num).toDouble() / height * viewport.height;
      final depth = (item['depth'] as num).toDouble();
      if (!x.isFinite || !y.isFinite || !depth.isFinite) continue;
      items.add(RoomMarker(
          id: item['id'] as String,
          label: item['label'] as String,
          floor: item['floor'] as String,
          selected: item['selected'] == true,
          activeFloor: item['active_floor'] == true,
          x: x,
          y: y,
          depth: depth,
          worldPosition: List<double>.unmodifiable(
              (item['world_position'] as List)
                  .map((n) => (n as num).toDouble()))));
    }
    items.sort((a, b) {
      if (a.selected != b.selected) return a.selected ? 1 : -1;
      final depth = b.depth.compareTo(a.depth);
      return depth == 0 ? a.id.compareTo(b.id) : depth;
    });
    return items;
  }
}

/// Bottom-center anchor without guessing the caller's Widget dimensions.
class RoomMarkerLayout extends SingleChildLayoutDelegate {
  const RoomMarkerLayout(this.anchor);
  final Offset anchor;
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();
  @override
  Offset getPositionForChild(Size size, Size childSize) =>
      Offset(anchor.dx - childSize.width / 2, anchor.dy - childSize.height);
  @override
  bool shouldRelayout(RoomMarkerLayout oldDelegate) =>
      oldDelegate.anchor != anchor;
}
