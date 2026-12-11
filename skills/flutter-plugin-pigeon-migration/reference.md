# Platform-specific Pigeon Reference

Platform-by-platform details for implementing Pigeon-generated interfaces. Each section covers registration, synchronous and async method implementation, FlutterApi usage, EventChannel streaming, and error handling.

---

## Table of contents

- [Android — Kotlin](#android--kotlin)
- [Android — Java](#android--java)
- [iOS / macOS — Swift](#ios--macos--swift)
- [iOS / macOS — Objective-C](#ios--macos--objective-c)
- [Windows — C++](#windows--c)
- [Linux — GObject](#linux--gobject)

---

## Android — Kotlin

### PigeonOptions

```dart
kotlinOut: 'android/src/main/kotlin/com/example/my_plugin/Messages.g.kt',
kotlinOptions: KotlinOptions(package: 'com.example.my_plugin'),
```

### Registration

In `onAttachedToEngine`, replace the old `setMethodCallHandler` with `setUp`:

```kotlin
class MyPlugin : FlutterPlugin {
  override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    MyPluginApi.setUp(binding.binaryMessenger, MyPluginApiImpl())
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    // Pass null to unregister the handler
    MyPluginApi.setUp(binding.binaryMessenger, null)
  }
}
```

### Synchronous methods

```kotlin
class MyPluginApiImpl : MyPluginApi {
  override fun getPlatformVersion(): String =
    "Android ${android.os.Build.VERSION.RELEASE}"

  override fun add(a: Long, b: Long): Long = a + b
}
```

> Pigeon maps Dart `int` → Kotlin `Long`, Dart `double` → Kotlin `Double`.

### Async methods (`@async`)

```kotlin
override fun search(request: SearchRequest, callback: (Result<SearchReply>) -> Unit) {
  // Run work, then resolve:
  val reply = SearchReply(results = listOf("foo"), hasMore = false)
  callback(Result.success(reply))
}
```

### FlutterApi — calling Dart from native

```kotlin
val flutterApi = MyPluginFlutterApi(binding.binaryMessenger)
flutterApi.onEvent("tap", mapOf()) { result ->
  // result is Result<Unit>; check for errors if needed
}
```

### EventChannelApi — streaming

```kotlin
class MyStreamHandler : StreamEventsStreamHandler() {
  private var eventSink: PigeonEventSink<PlatformEvent>? = null

  override fun onListen(p0: Any?, sink: PigeonEventSink<PlatformEvent>) {
    eventSink = sink
    // Push events:
    eventSink?.success(SuccessEvent(data = "hello"))
    // End the stream:
    eventSink?.endOfStream()
  }

  override fun onCancel(p0: Any?) {
    eventSink = null
  }
}

// Register:
MyEventApi.register(binding.binaryMessenger, MyStreamHandler())
```

### Error handling

```kotlin
// In a sync method:
throw FlutterError("NOT_FOUND", "Item not found", "id=42")

// In an async method:
callback(Result.failure(FlutterError("TIMEOUT", "Request timed out", null)))
```

Thrown exceptions from sync methods are automatically converted to `PlatformException` on the Dart side.

### Multi-instance

```kotlin
MyPluginApi.setUp(binaryMessenger, impl, messageChannelSuffix = instanceId)
```

---

## Android — Java

### PigeonOptions

```dart
javaOut: 'android/src/main/java/com/example/my_plugin/Messages.g.java',
javaOptions: JavaOptions(package: 'com.example.my_plugin'),
```

### Registration

```java
public class MyPlugin implements FlutterPlugin {
  @Override
  public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
    MyPluginApi.setUp(binding.getBinaryMessenger(), new MyPluginApiImpl());
  }

  @Override
  public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
    MyPluginApi.setUp(binding.getBinaryMessenger(), null);
  }
}
```

### Synchronous methods

```java
class MyPluginApiImpl implements MyPluginApi {
  @NonNull
  @Override
  public String getPlatformVersion() {
    return "Android " + android.os.Build.VERSION.RELEASE;
  }

  @Override
  public long add(long a, long b) { return a + b; }
}
```

### Async methods (`@async`)

```java
@Override
public void search(@NonNull SearchRequest request,
                   @NonNull Messages.Result<SearchReply> callback) {
  SearchReply reply = new SearchReply(List.of("foo"), false);
  callback.success(reply);
  // On error:
  // callback.error(new FlutterError("code", "message", "details"));
}
```

### FlutterApi — calling Dart from native

```java
MyPluginFlutterApi flutterApi = new MyPluginFlutterApi(binaryMessenger);
flutterApi.onEvent("tap", new HashMap<>(), result -> {});
```

### Error handling

```java
// Sync method:
throw new FlutterError("NOT_FOUND", "Item not found", "id=42");

// Async method:
callback.error(new FlutterError("TIMEOUT", "Timed out", null));
```

---

## iOS / macOS — Swift

### PigeonOptions

```dart
// iOS
swiftOut: 'ios/Classes/Messages.g.swift',

// macOS
swiftOut: 'macos/Classes/Messages.g.swift',
```

A federated plugin with both iOS and macOS targets will have two separate `PigeonOptions` invocations (one per platform package) or two separate definition files pointing to the respective output paths.

### Registration

In `SwiftMyPlugin.register(with:)` (or `AppDelegate` for app-level plugins):

```swift
public class SwiftMyPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    #if os(macOS)
    let messenger = registrar.messenger
    #else
    let messenger = registrar.messenger()
    #endif
    MyPluginApi.setUp(binaryMessenger: messenger, api: MyPluginApiImpl())
  }
}
```

### Synchronous methods

```swift
class MyPluginApiImpl: MyPluginApi {
  func getPlatformVersion() throws -> String {
    #if os(macOS)
    return "macOS \(ProcessInfo.processInfo.operatingSystemVersionString)"
    #else
    return "iOS \(UIDevice.current.systemVersion)"
    #endif
  }

  func add(_ a: Int64, to b: Int64) throws -> Int64 { a + b }
}
```

> Use `throws` for sync methods — throwing maps to a `PlatformException` on the Dart side.

### Async methods (`@async`)

```swift
func search(request: SearchRequest,
            completion: @escaping (Result<SearchReply, Error>) -> Void) {
  let reply = SearchReply(results: ["foo"], hasMore: false)
  completion(.success(reply))
  // On error:
  // completion(.failure(PigeonError(code: "code", message: "msg", details: nil)))
}
```

### FlutterApi — calling Dart from native

```swift
let flutterApi = MyPluginFlutterApi(binaryMessenger: messenger)
flutterApi.onEvent(eventName: "tap", data: [:]) { result in
  // handle result if needed
}
```

### EventChannelApi — streaming

```swift
class MyStreamHandler: StreamEventsStreamHandler {
  var eventSink: PigeonEventSink<PlatformEvent>?

  override func onListen(
    withArguments arguments: Any?,
    sink: PigeonEventSink<PlatformEvent>
  ) {
    eventSink = sink
    eventSink?.success(SuccessEvent(data: "hello"))
    // eventSink?.endOfStream()
  }

  override func onCancel(withArguments arguments: Any?) {
    eventSink = nil
  }
}

// Register:
MyEventApi.register(with: registrar, streamHandler: MyStreamHandler())
```

### Error handling

```swift
// Sync method — use throw:
throw PigeonError(code: "NOT_FOUND", message: "Item not found", details: "id=42")

// Async method — use completion:
completion(.failure(PigeonError(code: "TIMEOUT", message: "Timed out", details: nil)))
```

### Custom naming

Use `@ObjCSelector` and `@SwiftFunction` in the definition to control Swift method signatures:

```dart
@ObjCSelector('addNumber:toNumber:')
@SwiftFunction('add(_:to:)')
int add(int a, int b);
```

Generated Swift: `func add(_ a: Int64, to b: Int64) throws -> Int64`

### Data class shape

By default, Pigeon generates Swift `struct`s. To get a `class` instead (e.g., for subclassing):

```dart
@SwiftClass
class MyData { ... }
```

### Multi-instance

```swift
MyPluginApi.setUp(
  binaryMessenger: messenger,
  api: impl,
  messageChannelSuffix: instanceId
)
```

---

## iOS / macOS — Objective-C

### PigeonOptions

```dart
objcHeaderOut: 'ios/Classes/Messages.g.h',
objcSourceOut: 'ios/Classes/Messages.g.m',
objcOptions: ObjCOptions(prefix: 'PGN'),
```

A unique prefix is **required** — ObjC has no namespaces. Expose the generated header in the plugin's umbrella header only if downstream consumers need it.

### Registration

```objc
// MyPlugin.m
#import "Messages.g.h"

@implementation MyPlugin
+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar>*)registrar {
  MyPluginApiImpl *api = [[MyPluginApiImpl alloc] init];
  PGNMyPluginApiSetup(registrar.messenger, api);
}
@end
```

### Synchronous methods

```objc
@interface MyPluginApiImpl : NSObject <PGNMyPluginApi>
@end

@implementation MyPluginApiImpl
- (nullable NSString *)getPlatformVersionWithError:(FlutterError **)error {
  return [@"iOS " stringByAppendingString:
    [[UIDevice currentDevice] systemVersion]];
}

- (NSNumber *)addA:(NSInteger)a b:(NSInteger)b error:(FlutterError **)error {
  return @(a + b);
}
@end
```

> Sync methods take an `NSError **error` out-parameter. Set `*error` to signal failure.

### Async methods (`@async`)

```objc
- (void)searchRequest:(PGNSearchRequest *)request
           completion:(void (^)(PGNSearchReply *_Nullable, FlutterError *_Nullable))completion {
  PGNSearchReply *reply = [PGNSearchReply makeWithResults:@[@"foo"] hasMore:@NO];
  completion(reply, nil);
  // On error:
  // completion(nil, [FlutterError errorWithCode:@"code" message:@"msg" details:nil]);
}
```

### FlutterApi — calling Dart from native

```objc
PGNMyPluginFlutterApi *flutterApi =
  [[PGNMyPluginFlutterApi alloc] initWithBinaryMessenger:messenger];
[flutterApi onEventEventName:@"tap" data:@{} completion:^(FlutterError *error) {}];
```

### Error handling

```objc
// Sync:
*error = [FlutterError errorWithCode:@"NOT_FOUND"
                             message:@"Item not found"
                             details:@"id=42"];
return nil;

// Async:
completion(nil, [FlutterError errorWithCode:@"TIMEOUT"
                                    message:@"Timed out"
                                    details:nil]);
```

### Nullable enums

ObjC cannot express nullable enums directly. Pigeon auto-wraps nullable enums in a generated box class (e.g., `PGNMyEnumBox`). Unwrap with `.value`.

---

## Windows — C++

### PigeonOptions

```dart
cppHeaderOut: 'windows/include/messages.g.h',
cppSourceOut: 'windows/src/messages.g.cpp',
cppOptions: CppOptions(namespace: 'my_plugin'),
```

### Registration

In your plugin's `RegisterWithRegistrar`:

```cpp
#include "include/messages.g.h"

void MyPlugin::RegisterWithRegistrar(flutter::PluginRegistrarWindows* registrar) {
  auto plugin = std::make_unique<MyPlugin>();
  MyPluginApi::SetUp(registrar->messenger(), plugin.get());
  registrar->AddPlugin(std::move(plugin));
}
```

Your plugin class must inherit from the generated interface:

```cpp
class MyPlugin : public flutter::Plugin, public my_plugin::MyPluginApi {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows* registrar);
  // ...
};
```

### Synchronous methods

```cpp
std::optional<FlutterError> MyPlugin::GetPlatformVersion(std::string* output) {
  *output = "Windows";
  return std::nullopt;  // no error
}

std::optional<FlutterError> MyPlugin::Add(int64_t a, int64_t b, int64_t* output) {
  *output = a + b;
  return std::nullopt;
}
```

> Output values are written to pointer parameters. Return `std::nullopt` for success, `FlutterError` for failure.

### Async methods (`@async`)

```cpp
void MyPlugin::Search(
    const SearchRequest& request,
    std::function<void(ErrorOr<SearchReply>)> result) {
  SearchReply reply;
  reply.set_results({"foo"});
  reply.set_has_more(false);
  result(reply);
  // On error:
  // result(FlutterError("code", "message", "details"));
}
```

### FlutterApi — calling Dart from native

```cpp
auto flutter_api = std::make_unique<MyPluginFlutterApi>(messenger);
flutter_api->OnEvent("tap", flutter::EncodableMap{},
                     [](const FlutterError* error) {});
```

### Error handling

```cpp
// Sync method:
return FlutterError("NOT_FOUND", "Item not found", "id=42");

// Async method:
result(FlutterError("TIMEOUT", "Timed out", flutter::EncodableValue()));
```

### Type mapping

| Dart         | C++                      |
| ------------ | ------------------------ |
| `int`        | `int64_t`                |
| `double`     | `double`                 |
| `bool`       | `bool`                   |
| `String`     | `std::string`            |
| `Uint8List`  | `std::vector<uint8_t>`   |
| `List<T>`    | `flutter::EncodableList` |
| `Map<K, V>`  | `flutter::EncodableMap`  |
| Custom class | Generated struct         |

---

## Linux — GObject

### PigeonOptions

```dart
gobjectHeaderOut: 'linux/messages.g.h',
gobjectSourceOut: 'linux/messages.g.cc',
gobjectOptions: GObjectOptions(module: 'MyPlugin'),
```

### Registration

```c
#include "messages.g.h"

static void my_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  MyPlugin* plugin = MY_PLUGIN(g_object_new(MY_PLUGIN_TYPE, nullptr));
  FlBinaryMessenger* messenger = fl_plugin_registrar_get_messenger(registrar);
  my_plugin_api_set_up(messenger, nullptr, MY_PLUGIN_API(plugin), nullptr, nullptr);
  g_object_unref(plugin);
}
```

Your plugin GObject type must implement the generated `MyPluginApiVTable`.

### Synchronous methods

```c
static MyPluginApiGetPlatformVersionResponse*
handle_get_platform_version(MyPluginApi* api, gpointer user_data) {
  return my_plugin_api_get_platform_version_response_new("Linux");
}

static MyPluginApiAddResponse*
handle_add(MyPluginApi* api, int64_t a, int64_t b, gpointer user_data) {
  return my_plugin_api_add_response_new(a + b);
}
```

### Async methods (`@async`)

```c
static void handle_search(MyPluginApi* api,
                           MyPluginSearchRequest* request,
                           FlBasicMessageChannelResponseHandle* response_handle,
                           gpointer user_data) {
  g_autoptr(FlValue) results = fl_value_new_list();
  fl_value_append_take(results, fl_value_new_string("foo"));

  g_autoptr(MyPluginSearchReply) reply =
    my_plugin_search_reply_new(results, FALSE);

  my_plugin_api_respond_search(api, response_handle, reply, nullptr);
}
```

### FlutterApi — calling Dart from native

```c
my_plugin_flutter_api_on_event(flutter_api, "tap", nullptr,
                                cancellable, on_event_cb, user_data);
```

### Error handling

```c
// Sync method — return nullptr and set the error response:
return my_plugin_api_get_platform_version_response_new_error(
    "NOT_FOUND", "Item not found", nullptr);

// Async method — pass error in respond call:
g_autoptr(GError) error = g_error_new(MY_PLUGIN_ERROR, 0, "Timed out");
my_plugin_api_respond_search(api, response_handle, nullptr, error);
```

### Type mapping

| Dart         | GObject                         |
| ------------ | ------------------------------- |
| `int`        | `int64_t`                       |
| `double`     | `gdouble`                       |
| `bool`       | `gboolean`                      |
| `String`     | `const gchar*`                  |
| `List`       | `FlValue*` (FL_VALUE_TYPE_LIST) |
| `Map`        | `FlValue*` (FL_VALUE_TYPE_MAP)  |
| Custom class | Generated GObject type          |

### Notes

- GObject is verbose by design — expect more boilerplate than other platforms
- The generated vtable pattern (`MyPluginApiVTable`) is how method dispatch works; assign your handler functions to the struct fields during registration
- Memory management follows GObject conventions: use `g_autoptr` and `g_object_unref` appropriately
- Linux support is generally less documented upstream; refer to the generated `.g.h` header for the exact function signatures
