# Flutter catalog

Read this file only for Flutter apps and Flutter packages. The Dart catalog in [dart.md](dart.md) applies to them too.

## Contents

- [The Flutter SDK first](#the-flutter-sdk-first)
- [Very Good Ventures picks](#very-good-ventures-picks)
- [Competing packages](#competing-packages)
- [Flutter Favorites by need](#flutter-favorites-by-need)

## The Flutter SDK first

| Need                                   | Flutter API                                                     |
| -------------------------------------- | --------------------------------------------------------------- |
| One value that rebuilds a small widget | `ValueNotifier` + `ValueListenableBuilder`                      |
| Rebuild from any `Listenable`          | `ListenableBuilder`                                             |
| Pull to refresh                        | `RefreshIndicator`                                              |
| Search field with suggestions          | `SearchAnchor`, `Autocomplete`                                  |
| Swipe to dismiss, drag to reorder      | `Dismissible`, `ReorderableListView`                            |
| Animate between two widgets            | `AnimatedSwitcher`, `AnimatedCrossFade`                         |
| Implicit animations                    | `AnimatedContainer`, `AnimatedOpacity`, `TweenAnimationBuilder` |
| Date and time pickers                  | `showDatePicker`, `showDateRangePicker`, `showTimePicker`       |
| Form validation                        | `Form`, `TextFormField.validator`                               |
| Decode a large image at display size   | `Image.network(url, cacheWidth: ...)`                           |
| Heavy work off the UI thread           | `compute`, `Isolate.run`                                        |
| Localization                           | `flutter_localizations` + `intl` with `flutter gen-l10n`        |

## Very Good Ventures picks

When a project hasn't chosen yet, recommend these.

| Need               | Pick                                                          |
| ------------------ | ------------------------------------------------------------- |
| State management   | `bloc` + `flutter_bloc`                                       |
| Event concurrency  | `bloc_concurrency` (`restartable`, `droppable`, `sequential`) |
| Persist bloc state | `hydrated_bloc`                                               |
| Routing            | `go_router`                                                   |
| Value equality     | `equatable`                                                   |
| JSON               | `json_serializable` + `json_annotation`                       |
| Dependencies       | Constructor injection, `RepositoryProvider` for repositories  |
| Lints              | `very_good_analysis` (dev)                                    |
| Mocks              | `mocktail` (dev)                                              |
| Bloc tests         | `bloc_test` (dev)                                             |
| Stream operators   | `stream_transform`                                            |
| HTTP               | `http`                                                        |
| Errors and results | Sealed classes and exceptions, no functional library          |

A search bloc that debounces typing and drops stale requests needs no timer:

```dart
EventTransformer<E> debounceRestartable<E>(Duration duration) {
  return (events, mapper) =>
      restartable<E>().call(events.debounce(duration), mapper);
}

on<SearchQueryChanged>(
  _onQueryChanged,
  transformer: debounceRestartable(const Duration(milliseconds: 300)),
);
```

## Competing packages

Read the project's `pubspec.yaml` before recommending anything in this table. When the project uses a competitor, recommend within it and name the conflict in the report. Never propose a switch as part of a feature: it's a migration, and only the user starts one.

| Area             | VGV pick               | Competitors                                            | When the project uses a competitor                                    |
| ---------------- | ---------------------- | ------------------------------------------------------ | --------------------------------------------------------------------- |
| State management | `bloc`, `flutter_bloc` | `riverpod`, `provider`, `mobx`, `flutter_redux`, `get` | Use its own tools, such as Riverpod's `AsyncValue`. Don't add `bloc`. |
| Routing          | `go_router`            | `auto_route`, `beamer`                                 | Keep it. Don't add `go_router`.                                       |
| Mocks            | `mocktail`             | `mockito`                                              | Keep `mockito` in that package.                                       |
| Value equality   | `equatable`            | `freezed`, `built_value`, `dart_mappable`              | Follow the project's model style.                                     |
| JSON             | `json_serializable`    | `freezed`, `built_value`, `dart_mappable`              | Follow the project's model style.                                     |
| Dependencies     | Constructor injection  | `get_it`, `injectable`, `riverpod`                     | Register new services the way the project does.                       |
| Stream operators | `stream_transform`     | `rxdart`                                               | Use `rxdart` operators.                                               |
| HTTP             | `http`                 | `dio`, `chopper`                                       | Use the client the project has.                                       |
| Results          | Sealed classes         | `fpdart`, `dartz`                                      | Follow the project's `Either` style.                                  |
| Lints            | `very_good_analysis`   | `flutter_lints`, `lints`                               | Don't bring it up unless the user asks about lints.                   |

## Flutter Favorites by need

The Flutter team reviews [Flutter Favorites](https://pub.dev/packages?q=is%3Aflutter-favorite) for quality. Packages from the flutter.dev publisher are first-party.

| Need                           | Package                                     | Publisher                        |
| ------------------------------ | ------------------------------------------- | -------------------------------- |
| App folders (documents, cache) | `path_provider`                             | flutter.dev                      |
| Open links, mail, phone        | `url_launcher`                              | flutter.dev                      |
| Small key-value settings       | `shared_preferences`                        | flutter.dev                      |
| Secrets and tokens             | `flutter_secure_storage`                    | steenbakker.dev (not a Favorite) |
| Relational local database      | `drift`                                     | simonbinder.eu                   |
| SVG images                     | `flutter_svg`                               | flutter.dev                      |
| Google Fonts                   | `google_fonts`                              | flutter.dev                      |
| Network state                  | `connectivity_plus`                         | fluttercommunity.dev             |
| App version and build number   | `package_info_plus`                         | fluttercommunity.dev             |
| Device model and OS            | `device_info_plus`                          | fluttercommunity.dev             |
| Share sheet                    | `share_plus`                                | fluttercommunity.dev             |
| Local notifications            | `flutter_local_notifications`               | dexterx.dev                      |
| Paged, infinite lists          | `infinite_scroll_pagination`                | edsonbueno.com                   |
| Declarative animations         | `flutter_animate`                           | gskinner.com                     |
| Native splash screen           | `flutter_native_splash`                     | jonhanson.net                    |
| Location                       | `geolocator`                                | baseflow.com                     |
| Video and audio                | `video_player`, `just_audio`                | flutter.dev, ryanheise.com       |
| Sign in with Apple             | `sign_in_with_apple`                        | aboutyou.com                     |
| Crash and error reports        | `sentry_flutter`, `firebase_crashlytics`    | sentry.io, firebase.google.com   |
| Firebase                       | `firebase_core` and the `firebase_*` family | firebase.google.com              |
| Pick images from the gallery   | `image_picker`                              | flutter.dev (not a Favorite)     |

Check a package's platform support on pub.dev against the platforms the app ships to before recommending it. A plugin missing one of them is a con, or a skip.
