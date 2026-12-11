---
name: flutter-plugin-pigeon-migration
description: >-
  Step-by-step guide for migrating Flutter plugins from manual MethodChannel
  implementations to Pigeon. Use when migrating MethodChannels or EventChannels,
  setting up Pigeon, or defining type-safe APIs in any Flutter plugin context.
license: MIT
compatibility: Flutter plugins targeting Android (Kotlin/Java), iOS/macOS (Swift/ObjC), Windows (C++), Linux (GObject).
---

# Flutter Plugin Pigeon Migration

Pigeon generates type-safe platform channel code from a single Dart definition file. It replaces manual MethodChannel boilerplate — string method dispatch, Map-based serialization, duplicated type handling — with compiler-verified interfaces across all platforms.

## When to migrate

- The plugin has MethodChannel/EventChannel calls scattered across Dart and native code
- Arguments are passed as `Map<String, Object?>` and decoded manually on each platform
- Adding a new platform means duplicating all the method-dispatch and serialization logic
- You want the compiler to catch mismatches between Dart and native code

## Migration at a glance

| Before                         | After                              |
| ------------------------------ | ---------------------------------- |
| MethodChannel("my_plugin")     | ExampleHostApi() (generated)       |
| invokeMethod("doThing", {...}) | api.doThing(arg)(typed)            |
| setMethodCallHandler { ... }   | class Impl: ExampleHostApi (typed) |
| Map decoding on every platform | generated serialization everywhere |

---

## Step 1: Audit existing channels

Before touching any code, list everything the plugin currently does:

- All channel names (e.g., `"com.example/my_plugin"`)
- All method names and their argument/return types
- Any EventChannels (streaming)
- Any native-to-Dart callbacks (these become `@FlutterApi`)

This audit maps to the Pigeon definition you'll write next.

---

## Step 2: Add Pigeon to the project

```bash
flutter pub add pigeon --dev
```

In `pubspec.yaml`, also add `pigeon` to `dev_dependencies`. Then create the definition directory:

```bash
mkdir pigeons
```

Convention: definition files live in `pigeons/`, generated files get a `.g.dart` / `.g.swift` / `.g.kt` suffix.

---

## Step 3: Write the Pigeon definition file

Create `pigeons/messages.dart`. This file contains **only declarations** — no implementations, no imports from `lib/`.

### Minimal structure

```dart
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    // Add the platforms your plugin supports:
    kotlinOut: 'android/src/main/kotlin/com/example/my_plugin/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.example.my_plugin'),
    swiftOut: 'ios/Classes/Messages.g.swift',
    // macOS (if federated or multi-platform):
    // swiftOut: 'macos/Classes/Messages.g.swift',
    // Windows:
    // cppHeaderOut: 'windows/include/messages.g.h',
    // cppSourceOut: 'windows/src/messages.g.cpp',
    // cppOptions: CppOptions(namespace: 'my_plugin'),
  ),
)
```

### Data classes

Replace `Map<String, Object?>` arguments with typed classes:

```dart
class SearchRequest {
  final String query;
  final int maxResults;
  SearchRequest({required this.query, required this.maxResults});
}

class SearchReply {
  final List<String> results;
  final bool hasMore;
  SearchReply({required this.results, required this.hasMore});
}
```

### HostApi — Flutter calls native

One method per existing `invokeMethod` call:

```dart
@HostApi()
abstract class MyPluginApi {
  // Synchronous native call
  String getPlatformVersion();

  // Async (native uses a callback/completion internally)
  @async
  SearchReply search(SearchRequest request);

  // Custom naming for ObjC/Swift
  @ObjCSelector('addNumber:toNumber:')
  @SwiftFunction('add(_:to:)')
  int add(int a, int b);
}
```

### FlutterApi — native calls Dart

For any existing native-to-Dart callbacks or EventChannel-like push patterns where you want a callback interface (not streaming):

```dart
@FlutterApi()
abstract class MyPluginFlutterApi {
  void onEvent(String eventName, Map<String?, Object?> data);
}
```

### EventChannelApi — streaming

For EventChannels that push a stream of values:

```dart
// Define a sealed result type first
class PlatformEvent {
  PlatformEvent();
}

class SuccessEvent extends PlatformEvent {
  final String data;
  SuccessEvent({required this.data});
}

class ErrorEvent extends PlatformEvent {
  final String message;
  ErrorEvent({required this.message});
}

@EventChannelApi()
abstract class MyEventApi {
  PlatformEvent streamEvents();
}
```

> Note: `@EventChannelApi` is currently supported on Swift, Kotlin, and Dart only.

---

## Step 4: Generate code

```bash
dart run pigeon --input pigeons/messages.dart
```

This reads `@ConfigurePigeon` and writes all the output files. Re-run this every time you change `pigeons/messages.dart`. Commit the generated files — they're part of the public contract.

For federated plugins, run pigeon from each platform package root (or adjust output paths in `PigeonOptions` accordingly).

---

## Step 5: Implement the generated interfaces — native side

### Android (Kotlin)

The generated file contains an interface with the same methods. Implement it:

```kotlin
class MyPluginApiImpl : MyPluginApi {
  override fun getPlatformVersion(): String = "Android ${android.os.Build.VERSION.RELEASE}"

  override fun search(request: SearchRequest, callback: (Result<SearchReply>) -> Unit) {
    // Do the async work, then:
    callback(Result.success(SearchReply(results = listOf("foo"), hasMore = false)))
    // On error:
    // callback(Result.failure(FlutterError("code", "message", "details")))
  }

  override fun add(a: Long, b: Long): Long = a + b
}
```

Register in the plugin's `onAttachedToEngine` (replaces `setMethodCallHandler`):

```kotlin
class MyPlugin : FlutterPlugin {
  private var api: MyPluginApiImpl? = null

  override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    api = MyPluginApiImpl()
    MyPluginApi.setUp(binding.binaryMessenger, api)
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    MyPluginApi.setUp(binding.binaryMessenger, null)  // unregisters
    api = null
  }
}
```

### iOS / macOS (Swift)

```swift
class MyPluginApiImpl: MyPluginApi {
  func getPlatformVersion() throws -> String {
    return "iOS \(UIDevice.current.systemVersion)"
  }

  func search(request: SearchRequest,
              completion: @escaping (Result<SearchReply, Error>) -> Void) {
    let reply = SearchReply(results: ["foo"], hasMore: false)
    completion(.success(reply))
    // On error:
    // completion(.failure(PigeonError(code: "code", message: "message", details: nil)))
  }

  func add(_ a: Int64, to b: Int64) throws -> Int64 { a + b }
}
```

Register in `SwiftMyPlugin` (or `AppDelegate` for app-level):

```swift
public class SwiftMyPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let messenger = registrar.messenger()
    MyPluginApi.setUp(binaryMessenger: messenger, api: MyPluginApiImpl())
  }
}
```

### FlutterApi — calling Dart from native

Kotlin:

```kotlin
val flutterApi = MyPluginFlutterApi(binding.binaryMessenger)
flutterApi.onEvent("tap", mapOf("x" to 10.0)) { _ -> }
```

Swift:

```swift
let flutterApi = MyPluginFlutterApi(binaryMessenger: messenger)
flutterApi.onEvent(eventName: "tap", data: [:]) { _ in }
```

### EventChannelApi — streaming (Swift)

```swift
class MyStreamHandler: StreamEventsStreamHandler {
  var eventSink: PigeonEventSink<PlatformEvent>?

  override func onListen(withArguments arguments: Any?,
                         sink: PigeonEventSink<PlatformEvent>) {
    eventSink = sink
    // push events: eventSink?.success(SuccessEvent(data: "hello"))
    // end stream: eventSink?.endOfStream()
  }

  override func onCancel(withArguments arguments: Any?) {
    eventSink = nil
  }
}

// Register:
MyEventApi.register(with: registrar, streamHandler: MyStreamHandler())
```

---

## Step 6: Update the Dart side

### Replace invokeMethod calls

```dart
// Before
final result = await _channel.invokeMethod<String>('getPlatformVersion');

// After
final _api = MyPluginApi();
final result = await _api.getPlatformVersion();
```

### Implement FlutterApi (if used)

```dart
class MyFlutterApiHandler implements MyPluginFlutterApi {
  @override
  void onEvent(String eventName, Map<String?, Object?> data) {
    // handle the native push
  }
}

// Register (usually in plugin init):
MyPluginFlutterApi.setUp(MyFlutterApiHandler());
```

### Use EventChannelApi stream

```dart
// Generated:
final stream = MyEventApi().streamEvents();
stream.listen((event) {
  if (event is SuccessEvent) print(event.data);
  if (event is ErrorEvent) print(event.message);
});
```

---

## Step 7: Delete old channel code

Remove:

- `MethodChannel('...')` / `EventChannel('...')` declarations
- `setMethodCallHandler { call in ... }` blocks (native side)
- Manual `call.method` switch statements
- Map-based encoding/decoding (replaced by generated serialization)
- Old channel name string constants

---

## Federated plugin specifics

In a federated plugin, Pigeon lives in the **platform implementation package** (`my_plugin_android`, `my_plugin_ios`, etc.), not the app-facing package.

- The `pigeons/` directory and `@ConfigurePigeon` go in the platform package root
- Generated Dart file (`messages.g.dart`) goes inside the platform package's `lib/src/`
- The app-facing package and platform interface package don't use Pigeon directly
- The platform interface's abstract class stays manual — Pigeon handles the native bridge only

---

## Common patterns and gotchas

**Nullable types**: Use `String?`, `int?`, etc. in the definition. Generated code handles null safety across all platforms.

**Enums**: Define them as normal Dart enums in the definition file — Pigeon generates native equivalents.

**Versioning**: Generated code can break between Pigeon major versions. Both Dart and native sides must use the same generated file from the same Pigeon version. Never hand-edit generated files.

**Multi-instance plugins**: Pass a unique `messageChannelSuffix` string when setting up:

```dart
MyPluginApi(messageChannelSuffix: instanceId)
// and on native side:
MyPluginApi.setUp(binaryMessenger: messenger, api: impl, messageChannelSuffix: instanceId)
```

**Objective-C**: Requires `objcOptions: ObjCOptions(prefix: 'PGN')` — ObjC has no namespaces. Keep the generated header out of the public umbrella header unless needed.

**Threading**: For methods that must run on a background thread, annotate with:

```dart
@TaskQueue(type: TaskQueueType.serialBackgroundThread)
Future<void> heavyWork();
```

**Error handling**: Pigeon converts thrown exceptions to `PlatformException` on the Dart side automatically. Use `FlutterError` (Kotlin/Java) or `PigeonError` (Swift) to set structured error codes and details.

---

## Platform-specific reference

For detailed per-platform implementation patterns — registration, sync/async methods, FlutterApi calls, EventChannel streaming, error handling, and type mappings — read `reference.md`. It covers:

- **Android — Kotlin** and **Android — Java**
- **iOS / macOS — Swift** and **iOS / macOS — Objective-C**
- **Windows — C++**
- **Linux — GObject**

---

## Quick reference: annotation cheatsheet

| Annotation                             | Where                  | What it does                 |
| -------------------------------------- | ---------------------- | ---------------------------- |
| `@ConfigurePigeon(PigeonOptions(...))` | Top of definition file | Sets all output paths        |
| `@HostApi()`                           | Abstract class         | Flutter → Native             |
| `@FlutterApi()`                        | Abstract class         | Native → Flutter             |
| `@EventChannelApi()`                   | Abstract class         | Streaming native → Flutter   |
| `@async`                               | Method                 | Native impl uses callback    |
| `@ObjCSelector('...')`                 | Method                 | Custom ObjC selector         |
| `@SwiftFunction('...')`                | Method                 | Custom Swift function name   |
| `@TaskQueue(type: ...)`                | Method                 | Threading control            |
| `@SwiftClass`                          | Data class             | Emit Swift class, not struct |
