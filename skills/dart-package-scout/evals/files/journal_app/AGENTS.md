# journal_app

## Commands

- `flutter test`
- `dart run build_runner build -d`

## Code style

- State lives in Riverpod notifiers under `lib/<feature>/providers/`.
- Models use `freezed`.
- Before writing a helper, check whether the Dart SDK, a package already in `pubspec.yaml`, or a vetted package (dart.dev, tools.dart.dev, google.dev, Flutter Favorites) already does it. Propose it with a snippet, its pros and cons, and a recommendation, and ask before adding it. The `dart-package-scout` skill has the catalog.
