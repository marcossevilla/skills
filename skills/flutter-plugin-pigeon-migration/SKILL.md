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

Pigeon offers two ways to call native code: **platform channels** (stable, every platform) and **Native Interop** over FFI and JNI (a preview, Android, iOS, and macOS only, with extra tooling). A migration from MethodChannels lands on platform channels. This skill covers platform channels only; for Native Interop, follow the `native_interop_guide.md` that ships with the `pigeon` package.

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

This adds `pigeon` to `dev_dependencies`. Pigeon 30 needs Dart 3.12 (Flutter 3.44) or later to run; on an older SDK, pub picks an older Pigeon whose generated code can differ from the examples here. Then create the definition directory:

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
    // iOS and macOS: swiftOut also takes a list of paths.
    // swiftOut: ['ios/Classes/Messages.g.swift', 'macos/Classes/Messages.g.swift'],
    // Objective-C instead of Swift:
    // objcHeaderOut: 'ios/Classes/Messages.g.h',
    // objcSourceOut: 'ios/Classes/Messages.g.m',
    // objcOptions: ObjcOptions(prefix: 'PGN'),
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

  // Async: a `suspend` function in Kotlin, an `async` method in Swift,
  // and a callback in Java, Objective-C, C++, and GObject.
  // Use @asyncCallback for a callback in Kotlin and Swift too.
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
// An empty sealed parent, so Dart can switch over every event type
sealed class PlatformEvent {}

class SuccessEvent extends PlatformEvent {
  SuccessEvent({required this.data});
  String data;
}

class ErrorEvent extends PlatformEvent {
  ErrorEvent({required this.message});
  String message;
}

@EventChannelApi()
abstract class MyEventApi {
  PlatformEvent streamEvents();
}
```

> `@EventChannelApi` and `sealed` parents work only with the Swift, Kotlin, and Dart generators (Pigeon 30). Keep event channels for other platforms on a hand-written `EventChannel`.

---

## Step 4: Generate code

```bash
dart run pigeon --input pigeons/messages.dart
```

This reads `@ConfigurePigeon` and writes all the output files. Re-run this every time you change `pigeons/messages.dart`. Commit the generated files, and keep generated types out of the plugin's public API: Pigeon changes its generated code between versions, so exposing it would break the plugin's users on a Pigeon upgrade.

For federated plugins, run pigeon from each platform package root (or adjust output paths in `PigeonOptions` accordingly).

---

## Step 5: Implement the generated interfaces — native side

### Android (Kotlin)

The generated file contains an interface with the same methods. Implement it:

```kotlin
class MyPluginApiImpl : MyPluginApi {
  override fun getPlatformVersion(): String = "Android ${android.os.Build.VERSION.RELEASE}"

  // @async generates a suspend function. Throw FlutterError to fail.
  override suspend fun search(request: SearchRequest): SearchReply {
    return SearchReply(results = listOf("foo"), hasMore = false)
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

  // @async generates an async method. Throw PigeonError to fail.
  func search(request: SearchRequest) async throws -> SearchReply {
    return SearchReply(results: ["foo"], hasMore: false)
  }

  func add(_ a: Int64, to b: Int64) throws -> Int64 { a + b }
}
```

Register in `SwiftMyPlugin` (or `AppDelegate` for app-level):

```swift
public class SwiftMyPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let messenger = registrar.messenger()
    // Swift puts setUp on a separate <Api>Setup class.
    MyPluginApiSetup.setUp(binaryMessenger: messenger, api: MyPluginApiImpl())
  }
}
```

### FlutterApi — calling Dart from native

In Kotlin and Swift, FlutterApi calls are `suspend` and `async` functions.

Kotlin:

```kotlin
val flutterApi = MyPluginFlutterApi(binding.binaryMessenger)
// scope: a CoroutineScope the plugin owns, cancelled in onDetachedFromEngine
scope.launch { flutterApi.onEvent("tap", mapOf("x" to 10.0)) }
```

Swift:

```swift
let flutterApi = MyPluginFlutterApi(binaryMessenger: messenger)
Task { try await flutterApi.onEvent(eventName: "tap", data: [:]) }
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

// Register on the generated handler class, named after the method:
StreamEventsStreamHandler.register(with: registrar.messenger(), streamHandler: MyStreamHandler())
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

Pigeon generates a top-level function named after the method:

```dart
streamEvents().listen((event) {
  switch (event) {
    case SuccessEvent(:final data):
      _onData(data);
    case ErrorEvent(:final message):
      _onError(message);
  }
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
```

```kotlin
MyPluginApi.setUp(binaryMessenger, impl, messageChannelSuffix = instanceId)
```

```swift
MyPluginApiSetup.setUp(binaryMessenger: messenger, api: impl, messageChannelSuffix: instanceId)
```

**Objective-C**: Set a unique prefix with `objcOptions: ObjcOptions(prefix: 'PGN')`, since ObjC has no namespaces. Keep the generated header out of the public umbrella header unless needed.

**Threading**: For methods that must run on a background thread, annotate with:

```dart
@TaskQueue(type: TaskQueueType.serialBackgroundThread)
Future<void> heavyWork();
```

**Error handling**: Errors reach Dart as `PlatformException`. Throw `FlutterError` (Kotlin, Java) or `PigeonError` (Swift) from sync methods, and from `@async` methods in Kotlin and Swift; Swift can't throw `FlutterError` because it isn't a `Swift.Error`. Callback-style methods (`@asyncCallback`, and `@async` in Java, Objective-C, C++, and GObject) return the error through the callback instead.

---

## Platform-specific reference

For detailed per-platform implementation patterns — registration, sync/async methods, FlutterApi calls, EventChannel streaming, error handling, and type mappings — read [reference.md](reference.md). It covers:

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
| `@async`                               | Method                 | `suspend` / `async` native   |
| `@asyncCallback`                       | Method                 | Callback-style native impl   |
| `@ObjCSelector('...')`                 | Method                 | Custom ObjC selector         |
| `@SwiftFunction('...')`                | Method                 | Custom Swift function name   |
| `@TaskQueue(type: ...)`                | Method                 | Threading control            |
| `@SwiftClass()`                        | Data class             | Emit Swift class, not struct |
