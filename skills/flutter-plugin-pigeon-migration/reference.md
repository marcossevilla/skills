# Platform-specific Pigeon Reference

Platform-by-platform details for implementing Pigeon-generated interfaces with platform channels, checked against Pigeon 30. Each section covers registration, synchronous and async method implementation, FlutterApi usage, EventChannel streaming, and error handling. Generated code changes between Pigeon versions: when a signature here doesn't match, the generated file is right.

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

### Async methods

`@async` generates a `suspend` function:

```kotlin
override suspend fun search(request: SearchRequest): SearchReply {
  return SearchReply(results = listOf("foo"), hasMore = false)
}
```

`@asyncCallback` generates a callback instead:

```kotlin
override fun search(request: SearchRequest, callback: (Result<SearchReply>) -> Unit) {
  callback(Result.success(SearchReply(results = listOf("foo"), hasMore = false)))
}
```

### FlutterApi — calling Dart from native

FlutterApi methods are `suspend` functions:

```kotlin
val flutterApi = MyPluginFlutterApi(binding.binaryMessenger)
scope.launch {
  // Throws FlutterError if the Dart side fails or isn't set up
  flutterApi.onEvent("tap", mapOf())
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

// Register on the generated handler class, named after the method.
// Keep the returned channel to change or remove the handler later.
StreamEventsStreamHandler.register(binding.binaryMessenger, MyStreamHandler())
```

### Error handling

```kotlin
// In a sync or @async method:
throw FlutterError("NOT_FOUND", "Item not found", "id=42")

// In an @asyncCallback method:
callback(Result.failure(FlutterError("TIMEOUT", "Request timed out", null)))
```

Exceptions thrown from sync and `@async` methods become `PlatformException` on the Dart side.

### Multi-instance

```kotlin
MyPluginApi.setUp(binaryMessenger, impl, messageChannelSuffix = instanceId)
```

---

## Android — Java

### PigeonOptions

```dart
javaOut: 'android/src/main/java/com/example/my_plugin/Messages.java',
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

  @NonNull
  @Override
  public Long add(@NonNull Long a, @NonNull Long b) { return a + b; }
}
```

### Async methods (`@async` and `@asyncCallback`)

Java gets a callback for both annotations:

```java
@Override
public void search(@NonNull SearchRequest request,
                   @NonNull Messages.Result<SearchReply> result) {
  SearchReply reply = new SearchReply.Builder()
      .setResults(List.of("foo"))
      .setHasMore(false)
      .build();
  result.success(reply);
  // On error:
  // result.error(new FlutterError("code", "message", "details"));
}
```

### FlutterApi — calling Dart from native

A method that returns `void` takes a `VoidResult`, which has two methods, so pass an anonymous class rather than a lambda:

```java
MyPluginFlutterApi flutterApi = new MyPluginFlutterApi(binaryMessenger);
flutterApi.onEvent("tap", new HashMap<>(), new Messages.VoidResult() {
  @Override
  public void success() {}

  @Override
  public void error(@NonNull Throwable error) {}
});
```

### Error handling

```java
// Sync method:
throw new FlutterError("NOT_FOUND", "Item not found", "id=42");

// Async method:
result.error(new FlutterError("TIMEOUT", "Timed out", null));
```

---

## iOS / macOS — Swift

### PigeonOptions

```dart
// One platform:
swiftOut: 'ios/Classes/Messages.g.swift',

// iOS and macOS from one definition file:
swiftOut: ['ios/Classes/Messages.g.swift', 'macos/Classes/Messages.g.swift'],
```

### Registration

Swift puts `setUp` on a generated `<Api>Setup` class. In `register(with:)` (or `AppDelegate` for app-level code):

```swift
public class MyPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    #if os(macOS)
    let messenger = registrar.messenger
    #else
    let messenger = registrar.messenger()
    #endif
    MyPluginApiSetup.setUp(binaryMessenger: messenger, api: MyPluginApiImpl())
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

> Sync methods are `throws`; throwing maps to a `PlatformException` on the Dart side.

### Async methods

`@async` generates an `async throws` method:

```swift
func search(request: SearchRequest) async throws -> SearchReply {
  return SearchReply(results: ["foo"], hasMore: false)
}
```

`@asyncCallback` generates a completion handler instead:

```swift
func search(request: SearchRequest,
            completion: @escaping (Result<SearchReply, Error>) -> Void) {
  completion(.success(SearchReply(results: ["foo"], hasMore: false)))
}
```

### FlutterApi — calling Dart from native

FlutterApi methods are `async throws` and run on the main actor:

```swift
let flutterApi = MyPluginFlutterApi(binaryMessenger: messenger)
Task {
  try await flutterApi.onEvent(eventName: "tap", data: [:])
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

// Register on the generated handler class, named after the method:
StreamEventsStreamHandler.register(with: messenger, streamHandler: MyStreamHandler())
```

### Error handling

Use `PigeonError`: `FlutterError` doesn't conform to `Swift.Error`, so it can't be thrown.

```swift
// Sync or @async method — throw:
throw PigeonError(code: "NOT_FOUND", message: "Item not found", details: "id=42")

// @asyncCallback method — use completion:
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

By default, Pigeon generates Swift `struct`s, which don't support recursive data or Objective-C interop. To get a `class` instead:

```dart
@SwiftClass()
class MyData { ... }
```

### Multi-instance

```swift
MyPluginApiSetup.setUp(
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
objcOptions: ObjcOptions(prefix: 'PGN'),
```

Set a unique prefix: ObjC has no namespaces. Expose the generated header in the plugin's umbrella header only if downstream consumers need it.

### Registration

```objc
// MyPlugin.m
#import "Messages.g.h"

@implementation MyPlugin
+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar>*)registrar {
  MyPluginApiImpl *api = [[MyPluginApiImpl alloc] init];
  SetUpPGNMyPluginApi(registrar.messenger, api);
}
@end
```

### Synchronous methods

```objc
@interface MyPluginApiImpl : NSObject <PGNMyPluginApi>
@end

@implementation MyPluginApiImpl
- (nullable NSString *)getPlatformVersionWithError:(FlutterError *_Nullable *_Nonnull)error {
  return [@"iOS " stringByAppendingString:
    [[UIDevice currentDevice] systemVersion]];
}

// Named by @ObjCSelector('addNumber:toNumber:')
- (nullable NSNumber *)addNumber:(NSInteger)a
                        toNumber:(NSInteger)b
                           error:(FlutterError *_Nullable *_Nonnull)error {
  return @(a + b);
}
@end
```

> Sync methods take a `FlutterError **error` out-parameter. Set `*error` to signal failure.

### Async methods (`@async` and `@asyncCallback`)

Objective-C gets a completion block for both annotations:

```objc
- (void)searchRequest:(PGNSearchRequest *)request
           completion:(void (^)(PGNSearchReply *_Nullable, FlutterError *_Nullable))completion {
  PGNSearchReply *reply = [PGNSearchReply makeWithResults:@[@"foo"] hasMore:NO];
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

### Multi-instance

```objc
SetUpPGNMyPluginApiWithSuffix(registrar.messenger, api, instanceId);
PGNMyPluginFlutterApi *flutterApi =
  [[PGNMyPluginFlutterApi alloc] initWithBinaryMessenger:messenger
                                    messageChannelSuffix:instanceId];
```

### Nullable enums

ObjC cannot express nullable enums directly. Pigeon wraps nullable enums in a generated box class (e.g., `PGNMyEnumBox`). Unwrap with `.value`.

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

Sync methods return `ErrorOr<T>`: the value on success, a `FlutterError` on failure.

```cpp
ErrorOr<std::string> MyPlugin::GetPlatformVersion() { return "Windows"; }

ErrorOr<int64_t> MyPlugin::Add(int64_t a, int64_t b) { return a + b; }
```

### Async methods (`@async` and `@asyncCallback`)

```cpp
void MyPlugin::Search(
    const SearchRequest& request,
    std::function<void(ErrorOr<SearchReply> reply)> result) {
  SearchReply reply;
  reply.set_results({"foo"});
  reply.set_has_more(false);
  result(reply);
  // On error:
  // result(FlutterError("code", "message", "details"));
}
```

### FlutterApi — calling Dart from native

FlutterApi methods take separate success and error callbacks:

```cpp
auto flutter_api = std::make_unique<MyPluginFlutterApi>(messenger);
flutter_api->OnEvent(
    "tap", flutter::EncodableMap{},
    []() {},
    [](const FlutterError& error) {});
```

### Error handling

```cpp
// Sync method:
return FlutterError("NOT_FOUND", "Item not found", "id=42");

// Async method:
result(FlutterError("TIMEOUT", "Timed out", flutter::EncodableValue()));
```

### Multi-instance

```cpp
MyPluginApi::SetUp(registrar->messenger(), plugin.get(), instance_id);
auto flutter_api = std::make_unique<MyPluginFlutterApi>(messenger, instance_id);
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
| Custom class | Generated class          |

Nullable arguments arrive as pointers (`const std::string*`), `nullptr` when absent.

---

## Linux — GObject

### PigeonOptions

```dart
gobjectHeaderOut: 'linux/messages.g.h',
gobjectSourceOut: 'linux/messages.g.cc',
gobjectOptions: GObjectOptions(module: 'MyPlugin'),
```

Every generated name starts with the module, then the API: with `module: 'MyPlugin'` and an API named `MyPluginApi`, functions start with `my_plugin_my_plugin_api_` and types with `MyPluginMyPluginApi`. Without `module`, Pigeon derives it from `dartPackageName`. Check the generated `.g.h` for the exact names.

### Registration

Handlers go in a static vtable, which `set_method_handlers` connects:

```c
#include "messages.g.h"

static MyPluginMyPluginApiVTable api_vtable = {
    .get_platform_version = handle_get_platform_version,
    .add = handle_add,
    .search = handle_search};

static void my_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  MyPlugin* plugin = MY_PLUGIN(g_object_new(MY_PLUGIN_TYPE, nullptr));
  FlBinaryMessenger* messenger = fl_plugin_registrar_get_messenger(registrar);
  // messenger, suffix (or nullptr), vtable, user_data, user_data free function
  my_plugin_my_plugin_api_set_method_handlers(
      messenger, nullptr, &api_vtable, g_object_ref(plugin), g_object_unref);
  g_object_unref(plugin);
}
```

Call `my_plugin_my_plugin_api_clear_method_handlers(messenger, nullptr)` to unregister.

### Synchronous methods

Handlers receive the arguments and the `user_data` given at registration:

```c
static MyPluginMyPluginApiGetPlatformVersionResponse*
handle_get_platform_version(gpointer user_data) {
  return my_plugin_my_plugin_api_get_platform_version_response_new("Linux");
}

static MyPluginMyPluginApiAddResponse*
handle_add(int64_t a, int64_t b, gpointer user_data) {
  return my_plugin_my_plugin_api_add_response_new(a + b);
}
```

### Async methods (`@async` and `@asyncCallback`)

Async handlers get a response handle and answer through `respond_<method>`:

```c
static void handle_search(MyPluginSearchRequest* request,
                          MyPluginMyPluginApiResponseHandle* response_handle,
                          gpointer user_data) {
  g_autoptr(FlValue) results = fl_value_new_list();
  fl_value_append_take(results, fl_value_new_string("foo"));

  g_autoptr(MyPluginSearchReply) reply =
      my_plugin_search_reply_new(results, FALSE);

  my_plugin_my_plugin_api_respond_search(response_handle, reply);
}
```

### FlutterApi — calling Dart from native

Calls are GIO-style: start the call, then finish it in the callback.

```c
static void on_event_cb(GObject* object, GAsyncResult* result,
                        gpointer user_data) {
  g_autoptr(GError) error = nullptr;
  g_autoptr(MyPluginMyPluginFlutterApiOnEventResponse) response =
      my_plugin_my_plugin_flutter_api_on_event_finish(
          MY_PLUGIN_MY_PLUGIN_FLUTTER_API(object), result, &error);
  if (response == nullptr) {
    g_warning("Failed to call Dart: %s", error->message);
  }
}

self->flutter_api = my_plugin_my_plugin_flutter_api_new(messenger, nullptr);
my_plugin_my_plugin_flutter_api_on_event(self->flutter_api, "tap", data,
                                         nullptr, on_event_cb, self);
```

### Error handling

```c
// Sync method — return an error response:
g_autoptr(FlValue) details = fl_value_new_string("id=42");
return my_plugin_my_plugin_api_get_platform_version_response_new_error(
    "NOT_FOUND", "Item not found", details);

// Async method — respond with the error:
my_plugin_my_plugin_api_respond_error_search(
    response_handle, "TIMEOUT", "Timed out", nullptr);
```

### Type mapping

| Dart         | GObject                         |
| ------------ | ------------------------------- |
| `int`        | `int64_t`                       |
| `double`     | `double`                        |
| `bool`       | `gboolean`                      |
| `String`     | `const gchar*`                  |
| `List`       | `FlValue*` (FL_VALUE_TYPE_LIST) |
| `Map`        | `FlValue*` (FL_VALUE_TYPE_MAP)  |
| Custom class | Generated GObject type          |

### Notes

- GObject is verbose by design — expect more boilerplate than other platforms.
- Memory management follows GObject conventions: use `g_autoptr` and `g_object_unref`.
- The generated `.g.h` header documents every function; check it for exact signatures.
