# Preflight reference

Lookup tables for the checks in [SKILL.md](SKILL.md). The package tables
cover common packages; when a dependency isn't listed, read its README for the
permissions it needs.

## Layouts

What each template generates, for the checks that depend on the layout.

| Item                    | Very Good CLI (`very_good create flutter_app`)                                                                | Flutter create (`flutter create`)                                                                |
| ----------------------- | ------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| Entry points            | `lib/main_development.dart`, `lib/main_staging.dart`, `lib/main_production.dart`; shared `lib/bootstrap.dart` | `lib/main.dart`                                                                                  |
| Flavors                 | `development` (`.dev`), `staging` (`.stg`), `production` (no suffix)                                          | none                                                                                             |
| Android app name        | `manifestPlaceholders["appName"]` per flavor in `android/app/build.gradle.kts`; `[DEV]`/`[STG]` prefixes      | `android:label` in `android/app/src/main/AndroidManifest.xml`, set to the package name           |
| iOS app name            | `FLAVOR_APP_NAME` per configuration in `project.pbxproj`                                                      | `CFBundleDisplayName` in `ios/Runner/Info.plist`, the title-cased package name                   |
| Android icons           | `android/app/src/{main,development,staging}/res/`                                                             | `android/app/src/main/res/mipmap-*/ic_launcher.png` (Flutter logo)                               |
| iOS icons               | `ios/Runner/AppIcons/AppIcon{,-dev,-stg}.icon` (older apps: `Assets.xcassets/AppIcon*.appiconset`)            | `ios/Runner/Assets.xcassets/AppIcon.appiconset` (Flutter logo)                                   |
| Android release signing | `signingConfigs.release` from `key.properties` or `ANDROID_KEYSTORE_*` variables                              | debug key, with a `TODO`                                                                         |
| Release minify          | `isMinifyEnabled = true`                                                                                      | not set                                                                                          |
| `INTERNET` permission   | `debug` and `profile` manifests only                                                                          | `debug` and `profile` manifests only                                                             |
| Lints                   | `very_good_analysis`                                                                                          | `flutter_lints`                                                                                  |
| Localization            | `l10n.yaml`, ARB files in `lib/l10n/arb/`                                                                     | none                                                                                             |
| Sample code             | `lib/counter/`                                                                                                | `MyHomePage` and `_incrementCounter` in `lib/main.dart`                                          |
| Default description     | `--description`, else `A Very Good Project created by Very Good CLI.`                                         | `A new Flutter project.` (in `pubspec.yaml`, `README.md`, `web/index.html`, `web/manifest.json`) |
| Application ID          | `com.example.<name>` unless `--org-name` or `--application-id` was passed                                     | `com.example.<name>` unless `--org` was passed                                                   |

## Permission map

Dependency in `pubspec.yaml` → iOS `Info.plist` keys and Android
`<uses-permission>` entries it needs.

| Dependency                                          | iOS keys                                                                                                  | Android permissions                                |
| --------------------------------------------------- | --------------------------------------------------------------------------------------------------------- | -------------------------------------------------- |
| `camera`, `mobile_scanner`                          | `NSCameraUsageDescription` (`camera` with audio: `NSMicrophoneUsageDescription`)                          | `CAMERA` (`camera` with audio: `RECORD_AUDIO`)     |
| `image_picker`                                      | `NSPhotoLibraryUsageDescription`, `NSCameraUsageDescription`                                              | none (uses the system picker)                      |
| `photo_manager`                                     | `NSPhotoLibraryUsageDescription`, `NSPhotoLibraryAddUsageDescription`                                     | `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`            |
| `geolocator`, `location`                            | `NSLocationWhenInUseUsageDescription`                                                                     | `ACCESS_FINE_LOCATION` or `ACCESS_COARSE_LOCATION` |
| background location                                 | `NSLocationAlwaysAndWhenInUseUsageDescription`                                                            | `ACCESS_BACKGROUND_LOCATION`                       |
| `record`, `speech_to_text`, `flutter_sound`         | `NSMicrophoneUsageDescription` (`speech_to_text`: also `NSSpeechRecognitionUsageDescription`)             | `RECORD_AUDIO`                                     |
| `local_auth`                                        | `NSFaceIDUsageDescription`                                                                                | `USE_BIOMETRIC`                                    |
| `flutter_contacts`, `contacts_service`              | `NSContactsUsageDescription`                                                                              | `READ_CONTACTS` (`WRITE_CONTACTS` if it edits)     |
| `device_calendar`                                   | `NSCalendarsFullAccessUsageDescription`                                                                   | `READ_CALENDAR`, `WRITE_CALENDAR`                  |
| `flutter_blue_plus`                                 | `NSBluetoothAlwaysUsageDescription`                                                                       | `BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`              |
| `app_tracking_transparency`                         | `NSUserTrackingUsageDescription`                                                                          | none                                               |
| `health`                                            | `NSHealthShareUsageDescription`, `NSHealthUpdateUsageDescription`                                         | Health Connect permissions for each data type read |
| `firebase_messaging`, `flutter_local_notifications` | none (asked at runtime; needs the Push Notifications capability)                                          | `POST_NOTIFICATIONS`                               |
| `permission_handler`                                | Every key for each permission the app requests, and the matching `PERMISSION_*=1` macros in `ios/Podfile` | Every permission the app requests                  |

## Network packages

A dependency on any of these means the app uses the network, so the release
Android manifest needs `INTERNET`: `http`, `dio`, `chopper`, `retrofit`,
`graphql_flutter`, `ferry`, `grpc`, `web_socket_channel`, `supabase_flutter`,
any `firebase_*` or `cloud_*` package, `sentry_flutter`,
`cached_network_image`, `google_maps_flutter`, `webview_flutter`,
`video_player`, `url_launcher` (only when opening web pages in the app).
`Image.network` or `NetworkImage` in `lib/` counts too.

## Secret patterns

Search tracked files only, skipping `build/`, `*.lock`, generated files
(`*.g.dart`, `lib/l10n/gen/`), and binary files. `-r` replaces the match in
the output, so the secret never reaches it:

```sh
git ls-files -z -- ':!build/' ':!*.lock' ':!*.g.dart' ':!lib/l10n/gen/' \
  | xargs -0 rg -Hn --no-heading -r '[REDACTED]' -e '<pattern>' 2>/dev/null
```

Report the `file:line` and the kind of secret. Never print the match.

| Kind                     | Pattern                                                      | Result                                                                                                     |
| ------------------------ | ------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------- |
| Private key              | `-----BEGIN [A-Z ]*PRIVATE KEY-----`                         | FAIL                                                                                                       |
| AWS access key           | `AKIA[0-9A-Z]{16}`                                           | FAIL                                                                                                       |
| Stripe secret key        | `sk_live_[0-9a-zA-Z]{24,}`, `rk_live_[0-9a-zA-Z]{24,}`       | FAIL                                                                                                       |
| Stripe publishable key   | `pk_live_[0-9a-zA-Z]{24,}`                                   | WARN (public by design)                                                                                    |
| GitHub token             | `gh[pousr]_[0-9A-Za-z]{36,}`, `github_pat_[0-9A-Za-z_]{80,}` | FAIL                                                                                                       |
| Slack token              | `xox[abprs]-[0-9A-Za-z-]{10,}`                               | FAIL                                                                                                       |
| SendGrid key             | `SG\.[0-9A-Za-z_-]{22}\.[0-9A-Za-z_-]{43}`                   | FAIL                                                                                                       |
| OpenAI or Anthropic key  | `sk-(proj-)?[0-9A-Za-z_-]{32,}`, `sk-ant-[0-9A-Za-z_-]{32,}` | FAIL                                                                                                       |
| Google API key           | `AIza[0-9A-Za-z_-]{35}`                                      | FAIL in Dart code; WARN in `google-services.json`, `GoogleService-Info.plist`, or `firebase_options*.dart` |
| Firebase service account | `"type": "service_account"`                                  | FAIL                                                                                                       |

Last, look for hardcoded credentials with this pattern. Matches are often
false positives, so read each one and report a WARN only for a real value:

```regex
(?i)(api_?key|secret|token|password)\s*[:=]\s*['"][^'"]{12,}['"]
```
