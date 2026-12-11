# Dart catalog

Packages and SDK libraries that solve generic problems, grouped by need. Every package here comes from the dart.dev, tools.dart.dev, or google.dev publishers unless the entry says otherwise. Check that an API exists in the version the project resolves before showing it in a snippet.

## Contents

- [Signs in code](#signs-in-code)
- [The SDK first](#the-sdk-first)
- [Collections](#collections)
- [Async and streams](#async-and-streams)
- [Time](#time)
- [Text, encoding, and formats](#text-encoding-and-formats)
- [Files, processes, and CLIs](#files-processes-and-clis)
- [HTTP and servers](#http-and-servers)
- [Security](#security)
- [Code generation](#code-generation)
- [Testing](#testing)
- [dart-neats](#dart-neats)
- [quiver](#quiver)
- [Don't recommend](#dont-recommend)

## Signs in code

Hand-written patterns to look for in a diff, and what replaces each one.

| Pattern in the code                                                        | Use                                                                |
| -------------------------------------------------------------------------- | ------------------------------------------------------------------ |
| A loop that fills a `Map<K, List<V>>`                                      | `groupListsBy` / `groupBy` (`collection`)                          |
| `where(...)` then `isEmpty ? null : first`, or `firstWhere` inside a `try` | `firstWhereOrNull` (`collection`)                                  |
| `isEmpty ? null : first` on a plain list                                   | `firstOrNull` (`dart:core`)                                        |
| A copy of a list followed by `sort((a, b) => a.x.compareTo(b.x))`          | `sortedBy` (`collection`)                                          |
| `fold(0, (a, b) => a + b)`                                                 | `sum` (`collection`)                                               |
| A `for` loop that cuts a list with `sublist(i, i + n)`                     | `slices(n)` (`collection`)                                         |
| A loop that compares two lists or maps element by element                  | `ListEquality` / `DeepCollectionEquality` (`collection`)           |
| A list kept sorted by hand to always take the smallest item                | `HeapPriorityQueue` (`collection`)                                 |
| An attempt counter with `Future.delayed` in a loop                         | `retry` (dart-neats)                                               |
| `Timer? _debounce` with `_debounce?.cancel()`                              | `debounce` (`stream_transform`), or an event transformer in a bloc |
| A `bool _loaded` or `Future? _pending` field that caches one async result  | `AsyncMemoizer` / `AsyncCache` (`async`)                           |
| A counter of running futures to cap how many run at once                   | `Pool` (`pool`)                                                    |
| Several `StreamController`s merged by hand                                 | `StreamGroup.merge` (`async`)                                      |
| `Future.wait` on two futures of different types followed by casts          | `(futureA, futureB).wait` (`dart:async`)                           |
| A `Map` that drops its oldest entry when full                              | `LruMap` (`quiver`)                                                |
| Two maps kept in sync, key to value and value to key                       | `HashBiMap` (`quiver`)                                             |
| `'$dir/$name'`, `split('/')`, `lastIndexOf('.')` on paths                  | `path`                                                             |
| `DateTime.now()` in code that tests need to control                        | `clock`, with `fake_async` in tests                                |
| `print` for diagnostics in a library                                       | `logging`                                                          |
| `string.length` or `substring` on text a user typed                        | `characters`                                                       |
| Parsing `1.2.3` with `split('.')`                                          | `pub_semver`                                                       |
| Reading `args[i]` by hand in a `main`                                      | `args`                                                             |
| A map from file extension to content type                                  | `mime`                                                             |
| A `RegExp` that strips tags from HTML                                      | `sanitize_html` (to clean), `html` (to parse)                      |
| JSON encoded with sorted keys before hashing or signing                    | `canonical_json` (dart-neats)                                      |
| A hash, HMAC, or hex encoder written by hand                               | `crypto`, `convert`                                                |
| A query string built with `+` and `&`                                      | `Uri(queryParameters: ...)` (`dart:core`)                          |
| `jsonEncode` output re-indented by hand                                    | `JsonEncoder.withIndent('  ')` (`dart:convert`)                    |
| A YAML file edited with string replacement                                 | `yaml_edit`                                                        |
| `compute` or a manual `SendPort` setup for one heavy call                  | `Isolate.run` (`dart:isolate`)                                     |

## The SDK first

The SDK needs no dependency, so check it before any package.

| Need                                            | API                                                                            |
| ----------------------------------------------- | ------------------------------------------------------------------------------ |
| First, last, or single item or `null`           | `firstOrNull`, `lastOrNull`, `singleOrNull`, `elementAtOrNull` (`dart:core`)   |
| Items with their index                          | `indexed` (`dart:core`), giving `(int, T)` pairs                               |
| Drop the `null`s                                | `nonNulls` (`dart:core`)                                                       |
| Hash of several fields                          | `Object.hash(a, b, c)`, `Object.hashAll(items)`                                |
| A queue with fast adds and removes at both ends | `Queue` / `ListQueue` (`dart:collection`)                                      |
| A map or set kept sorted                        | `SplayTreeMap` / `SplayTreeSet` (`dart:collection`)                            |
| A map that keeps insertion order                | `LinkedHashMap` (the default `{}`)                                             |
| A set with custom equality                      | `HashSet(equals: ..., hashCode: ...)` (`dart:collection`)                      |
| A read-only view of a list or map               | `UnmodifiableListView` / `UnmodifiableMapView` (`dart:collection`)             |
| Wait for futures of different types             | `(fetchUser(), fetchOrders()).wait` (`dart:async`)                             |
| Turn a callback into a future                   | `Completer` (`dart:async`)                                                     |
| Run heavy work off the main isolate             | `Isolate.run` (`dart:isolate`), `compute` in Flutter                           |
| Pretty JSON, base64, UTF-8, line splitting      | `JsonEncoder.withIndent`, `base64Url`, `utf8`, `LineSplitter` (`dart:convert`) |
| Secure random numbers                           | `Random.secure()` (`dart:math`)                                                |
| Byte buffers                                    | `Uint8List`, `ByteData` (`dart:typed_data`)                                    |

## Collections

**`collection`** (dart.dev). Almost every project already has it in `pubspec.lock`, because Flutter and most packages depend on it.

- `groupListsBy`, `groupBy`, `firstWhereOrNull`, `sortedBy`, `sortedByCompare`, `slices`, `mapIndexed`, `whereNot`, `sum`, `average`, `maxOrNull`, `minBy`, `maxBy`
- `ListEquality`, `SetEquality`, `MapEquality`, `DeepCollectionEquality`
- `HeapPriorityQueue`, `QueueList`, `CanonicalizedMap`, `binarySearch`, `lowerBound`, `compareNatural`, `equalsIgnoreAsciiCase`

```dart
// Before
final byStatus = <OrderStatus, List<Order>>{};
for (final order in orders) {
  (byStatus[order.status] ??= []).add(order);
}

// After
final byStatus = orders.groupListsBy((order) => order.status);
```

```dart
final next = tasks.firstWhereOrNull((task) => !task.done);
final newestFirst = posts.sortedBy((post) => post.createdAt).reversed;
final total = cart.items.map((item) => item.price).sum;
```

**`typed_data`** (dart.dev): growable typed buffers such as `Uint8Buffer`.

**`fixnum`** (dart.dev): 64-bit integers that behave the same on the web as on native.

## Async and streams

**`async`** (dart.dev). Also usually in `pubspec.lock` already.

- `AsyncMemoizer`: run an async function once and share its result.
- `AsyncCache`: cache an async result for a `Duration`, or until `invalidate()`.
- `CancelableOperation`: a future that can be cancelled, such as a search the user replaced.
- `StreamGroup.merge`, `StreamQueue` (read a stream one event at a time), `StreamSplitter`, `FutureGroup`, `RestartableTimer`, `Result`.

```dart
final _profile = AsyncCache<Profile>(const Duration(minutes: 5));

Future<Profile> profile() => _profile.fetch(_api.fetchProfile);
```

**`stream_transform`** (tools.dart.dev): `debounce`, `throttle`, `audit`, `buffer`, `switchMap`, `combineLatest`, `startWith`, `takeUntil`, `scan`, `concurrentAsyncMap`. It covers what most apps take `rxdart` for, as extension methods on `Stream`, without new stream types.

```dart
queries
    .debounce(const Duration(milliseconds: 300))
    .switchMap((query) => Stream.fromFuture(_repository.search(query)));
```

**`pool`** (tools.dart.dev): cap how many async jobs run at once.

```dart
final pool = Pool(4);
final thumbnails = await Future.wait(
  images.map((image) => pool.withResource(() => resize(image))),
);
```

**`retry`** (google.dev, from dart-neats): retries with exponential backoff and jitter. See the example in the SKILL.md report.

**`stream_channel`** (tools.dart.dev): a two-way channel with a stream and a sink, such as a socket or an isolate.

## Time

**`clock`** (tools.dart.dev): replace `DateTime.now()` with `clock.now()`, so tests can set the time with `withClock`.

```dart
bool isExpired(Token token) => clock.now().isAfter(token.expiresAt);

test('expires after one hour', () {
  withClock(Clock.fixed(DateTime(2026, 1, 1, 13)), () {
    expect(isExpired(tokenIssuedAtNoon), isTrue);
  });
});
```

**`fake_async`** (dart.dev, dev dependency): move time forward in tests for timers, debounces, and retries, without waiting. Its `FakeAsync` also controls `clock`.

**`timezone`** (tools.dart.dev): IANA time zones and `TZDateTime`.

**`intl`** (dart.dev, Flutter Favorite): date and number formatting and messages. `DateFormat`, `NumberFormat.currency`, `NumberFormat.compact`.

## Text, encoding, and formats

| Need                                      | Package                | Publisher      |
| ----------------------------------------- | ---------------------- | -------------- |
| Grapheme-safe length, truncation, reverse | `characters`           | dart.dev       |
| Hex and percent encoding                  | `convert`              | dart.dev       |
| Parse YAML                                | `yaml`, `checked_yaml` | tools / google |
| Edit YAML and keep comments               | `yaml_edit`            | tools.dart.dev |
| Parse HTML                                | `html`                 | tools.dart.dev |
| Render Markdown to HTML                   | `markdown`             | tools.dart.dev |
| Tokenize text with a scanner              | `string_scanner`       | tools.dart.dev |
| Semantic versions and constraints         | `pub_semver`           | tools.dart.dev |
| MIME types from extensions or bytes       | `mime`                 | tools.dart.dev |
| HTTP headers, dates, media types          | `http_parser`          | dart.dev       |
| Logging with levels and named loggers     | `logging`              | dart.dev       |

```dart
// Before: cuts an emoji in half
final preview = text.length > 20 ? '${text.substring(0, 20)}…' : text;

// After
final chars = text.characters;
final preview = chars.length > 20 ? '${chars.take(20)}…' : text;
```

## Files, processes, and CLIs

| Need                                  | Package          | Publisher      |
| ------------------------------------- | ---------------- | -------------- |
| Join, split, and normalize paths      | `path`           | dart.dev       |
| Match files with globs                | `glob`           | tools.dart.dev |
| Watch files for changes               | `watcher`        | tools.dart.dev |
| A file system tests can replace       | `file`           | tools.dart.dev |
| Run processes that tests can replace  | `process`        | tools.dart.dev |
| Read the platform in a testable way   | `platform`       | dart.dev       |
| Parse command-line arguments          | `args`           | dart.dev       |
| ANSI colors, prompts, shell helpers   | `io`             | tools.dart.dev |
| SDK path and config folders for a CLI | `cli_util`       | tools.dart.dev |
| Read `package_config.json`            | `package_config` | tools.dart.dev |

```dart
final configFile = p.join(p.dirname(scriptPath), 'config', 'app.yaml');
final name = p.basenameWithoutExtension(configFile);
```

## HTTP and servers

| Need                                   | Package                                 | Publisher      |
| -------------------------------------- | --------------------------------------- | -------------- |
| HTTP client                            | `http`                                  | dart.dev       |
| Native HTTP stacks on Android and iOS  | `cronet_http`, `cupertino_http`         | dart.dev       |
| WebSockets                             | `web_socket_channel`                    | tools.dart.dev |
| OAuth2 client                          | `oauth2`                                | tools.dart.dev |
| HTTP server and middleware             | `shelf`, `shelf_router`, `shelf_static` | tools.dart.dev |
| Check that a URL is reachable and safe | `safe_url_check`                        | google.dev     |
| HTTP method names and checks           | `http_methods`                          | google.dev     |
| URI templates and matching             | `uri`                                   | google.dev     |

## Security

- **`crypto`** (dart.dev): SHA-1, SHA-256, SHA-512, MD5, HMAC.
- **`webcrypto`** (google.dev): WebCrypto on every platform, for encryption and signatures that `crypto` doesn't cover.
- **`pem`** (google.dev): read and write PEM blocks.
- **`sanitize_html`** (google.dev): clean HTML from users before rendering it.

```dart
final signature = Hmac(sha256, secret).convert(utf8.encode(payload)).toString();
```

Never write cryptography by hand. Recommend include even for a single call site.

## Code generation

- **`json_serializable`** + **`json_annotation`** (google.dev): `fromJson` and `toJson`.
- **`build_runner`** (tools.dart.dev): runs the generators.
- **`code_builder`**, **`source_gen`** (tools.dart.dev): writing a generator of your own.

Generated JSON code is worth it when a project has more than a few models, or deeply nested ones. For two or three flat models, hand-written `fromJson` is fine: recommend skip.

## Testing

All dev dependencies (`dev:` prefix in the `pub` tool).

| Need                                 | Package               | Publisher                |
| ------------------------------------ | --------------------- | ------------------------ |
| Mocks without code generation        | `mocktail`            | felangel.dev             |
| Bloc tests                           | `bloc_test`           | bloclibrary.dev          |
| Control time                         | `fake_async`, `clock` | dart.dev, tools.dart.dev |
| Temporary files and folders in tests | `test_descriptor`     | tools.dart.dev           |
| Test a CLI as a process              | `test_process`        | tools.dart.dev           |
| Assertions with better messages      | `checks`              | labs.dart.dev            |

Use `mocktail` over `mockito` unless the project already uses `mockito`.

## dart-neats

[google/dart-neats](https://github.com/google/dart-neats) holds small packages from Google, published under google.dev.

| Package              | Use it for                                                    |
| -------------------- | ------------------------------------------------------------- |
| `retry`              | Retries with exponential backoff                              |
| `sanitize_html`      | Clean HTML from users                                         |
| `canonical_json`     | JSON with one byte form per value, for hashing and signatures |
| `chunked_stream`     | Read a byte stream in chunks of a set size                    |
| `neat_cache`         | Cache with a Redis or in-memory backend, for servers          |
| `neat_periodic_task` | Periodic jobs on a server that don't overlap and stop cleanly |
| `safe_url_check`     | Check a URL from a user without reaching private networks     |
| `pem`                | PEM encoding                                                  |
| `slugid`             | Short URL-safe unique IDs                                     |
| `http_methods`       | HTTP method names                                             |
| `acyclic_steps`      | Steps with dependencies that run in order, once each          |

```dart
final scheduler = NeatPeriodicTaskScheduler(
  name: 'expire-sessions',
  interval: const Duration(minutes: 5),
  timeout: const Duration(minutes: 1),
  task: sessions.expireOld,
);
scheduler.start();
```

## quiver

**`quiver`** (google.dev) predates much of the SDK and `collection`. Recommend it only for what nothing else covers:

- `LruMap`: a map with a size limit that drops the least recently used entry.
- `ListMultimap`, `SetMultimap`: many values per key, with `add` and `remove` per value.
- `HashBiMap`: look up by key or by value.
- `MapCache`: a cache with a loader for missing keys.

```dart
final _recent = LruMap<String, SearchResult>(maximumSize: 20);

Future<SearchResult> search(String query) async =>
    _recent[query] ??= await _api.search(query);
```

Use something else for the rest of quiver:

| quiver                          | Use instead                               |
| ------------------------------- | ----------------------------------------- |
| `hash2`, `hash3`, `hashObjects` | `Object.hash`, `Object.hashAll`           |
| `Optional`                      | Nullable types                            |
| `Clock`                         | `clock`                                   |
| `enumerate`                     | `indexed`                                 |
| `zip`, `range`                  | Records, `List.generate`                  |
| `partition`                     | `slices` (`collection`)                   |
| `TreeSet`                       | `SplayTreeSet`                            |
| `isBlank`, `equalsIgnoreCase`   | `trim().isEmpty`, `equalsIgnoreAsciiCase` |

## Don't recommend

| Package                      | Why                                               |
| ---------------------------- | ------------------------------------------------- |
| `tuple`                      | Records replace it                                |
| `pedantic`, `effective_dart` | Discontinued; use `very_good_analysis` or `lints` |
| `dartz`, `fpdart`            | Sealed classes and exceptions do the job in Dart  |
| Any discontinued package     | pub.dev marks it; its page names the replacement  |
