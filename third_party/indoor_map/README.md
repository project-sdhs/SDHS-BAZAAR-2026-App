# indoor_map

Rust + wgpu indoor 3D maps for Flutter **Android and iOS**. The host owns every control and room-marker Widget, including its speech-bubble background and tail.

## Install the release package

Download **indoor-map-flutter-v0.1.0.zip** from [project-sdhs/digitech-map-3d Releases](https://github.com/project-sdhs/digitech-map-3d/releases/tag/v0.1.0), and extract its `indoor_map` folder into your app's `third_party` directory.

```yaml
dependencies:
  indoor_map:
    path: third_party/indoor_map
```

Run `flutter pub get`. The release ZIP includes native binaries; no Rust toolchain is needed. The repository is private, so your GitHub account needs access. GitHub's automatic source archives and a plain Git dependency do **not** include the binaries. This package is not published on pub.dev.

Restrict your Android app to the bundled ABIs. In `android/app/build.gradle.kts`, inside `android.defaultConfig`, use:

```kotlin
minSdk = 24
ndk { abiFilters += listOf("arm64-v8a", "x86_64") }
```

For APK builds, `flutter build apk --target-platform android-arm64,android-x64` also selects these targets.

Targets: Android API 24+ (arm64-v8a, x86_64); iOS 15+ (arm64 device, arm64 simulator). Intel iOS simulator, 32-bit Android, Flutter Web and Flutter Desktop are not provided by this adapter. Android Java 17 and the normal Flutter Android toolchain are needed. iOS uses CocoaPods and Xcode; set `platform :ios, '15.0'` in your app's Podfile. Swift Package Manager integration is not provided in this release.

For recent Flutter versions that default to Swift Package Manager, select CocoaPods in the **app's** `pubspec.yaml`:

```yaml
flutter:
  config:
    enable-swift-package-manager: false
```

## Minimal map

```dart
import 'package:flutter/material.dart';
import 'package:indoor_map/indoor_map.dart';

final mapController = IndoorMapController(); // One per mounted map; keep in State.
const mapJson = '''{
  "schema_version":1,"room_height":2.4,
  "floors":[{"id":"1F","elevation":0,"spaces":[
    {"id":"room-101","label":"101","kind":"room",
     "footprint":[[0,0],[8,0],[8,7],[0,7]]}
  ]}]
}''';

SizedBox(
  height: 500,
  child: IndoorMap(
    mapJson: mapJson,
    controller: mapController,
    onReady: () => mapController.setAppearance(labels: false),
    onSpaceClick: (id) => debugPrint('Selected: $id'),
    onError: (message) => debugPrint(message),
    roomMarkerBuilder: (context, room, actions) => ElevatedButton(
      onPressed: () async {
        try { await actions.select(); } catch (error) { debugPrint('$error'); }
      },
      child: Text('${room.floor} ${room.label}'),
    ),
  ),
)
```

The whole returned Widget is custom. Return `null` to hide a room; omit the builder to disable marker queries. The Widget's bottom-center follows a point inside the room roof. `roomMarkerScope` defaults to `RoomMarkerScope.activeFloor`; `rendered` includes all rendered floors while respecting Partition. `actions.focus()` moves the camera without firing the click callback. `overlayBuilder` stays above markers for host toolbars.

There is no automatic marker collision/occlusion handling. A map JSON is an approximate visualization, not navigation or evacuation certification. The package contains no school map assets.

## Building from source

In the repository root, build with `scripts/build-android.sh` (ANDROID_NDK_HOME required) and `scripts/build-apple.sh` (macOS required). Then this directory can be used as a path dependency. Do not mix old binaries with newer Dart/native source.

## Licenses

The package is MIT licensed. Release packages also include `OFL.txt` for Noto Sans KR and `licenses/` plus `THIRD_PARTY_NOTICES.md` for the linked Rust dependencies. Preserve these when redistributing.
