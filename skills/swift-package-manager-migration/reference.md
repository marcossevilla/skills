# Swift Package Manager Migration — Reference

## Version requirements

| Context          | Flutter minimum | Dart minimum | Notes                                 |
| ---------------- | --------------- | ------------ | ------------------------------------- |
| App integration  | 3.24.0          | —            | SPM off by default; must be enabled   |
| Plugin authoring | 3.41.0          | 3.11.0       | Required for FlutterFramework package |
| Swift tools      | —               | —            | `swift-tools-version: 5.9` minimum    |

Plugins must support both CocoaPods and SPM until the ecosystem fully transitions. Keep `.podspec` files intact.

---

## Package path conventions

Flutter generates ephemeral SPM packages next to the plugin's SPM package folder at build time.

| Plugin platform folder | FlutterFramework path (relative to `Package.swift`) |
| ---------------------- | --------------------------------------------------- |
| `ios/plugin_name/`     | `../FlutterFramework`                               |
| `macos/plugin_name/`   | `../FlutterFramework`                               |
| `darwin/plugin_name/`  | `../FlutterFramework`                               |

Never commit `.build/` or `.swiftpm/` — these are generated.

---

## Library name convention

SPM library names must use hyphens where the package name uses underscores:

```swift
// package name:  plugin_name
// library name:  plugin-name
.library(name: "plugin-name", targets: ["plugin_name"])
```

This is a Swift Package Manager requirement. Mismatching names will cause the product to fail to resolve.

---

## Common errors

### `requires minimum platform version X.Y`

```
Target Integrity: The package product 'plugin_name_ios' requires minimum platform version 14.0
for the iOS platform, but this target supports iOS 12.0
```

**Fix:** Raise the **Minimum Deployments** for the Runner target in Xcode, then run:

```sh
flutter build ios --config-only
```

### `no such module 'FlutterFramework'`

Flutter generates `FlutterFramework` into the ephemeral directory during a build. It will not exist until you run `flutter build` or `flutter run`. The package must not be opened in Xcode without a prior Flutter build.

### Adding plugin as a local package fails

When adding the plugin package locally in Xcode (right-click **Flutter > Add Files to "Runner"**), Xcode may store an absolute path. Change the entry in `project.pbxproj` to a relative path:

```
path = ../../ios/plugin_name; sourceTree = "<group>";
```

### CocoaPods lint fails after migration

The podspec `source_files` must match the new directory layout after moving source files to `Sources/plugin_name/`:

```ruby
s.source_files = 'plugin_name/Sources/plugin_name/**/*.{h,m,swift}'
```

Lint with:

```sh
pod lib lint ios/plugin_name.podspec \
  --configuration=Debug \
  --skip-tests \
  --use-modular-headers \
  --use-libraries
```

### `Bundle.module` crashes at runtime

`Bundle.module` only exists when the target is built by SPM **and** resources are declared in `Package.swift`. Guard every call with `#if SWIFT_PACKAGE`. If resources are missing from the `resources:` array, SPM will not embed them and `Bundle.module` will still compile but fail at runtime.

---

## Objective-C: public header placement

Public headers must live under `include/plugin_name/` inside the sources directory. SPM uses the directory name as the module's include path, so the header search path in `cSettings` must match:

```swift
cSettings: [
    .headerSearchPath("include/plugin_name"),
]
```

Import in `.m` files using the full relative path:

```objc
#import "include/plugin_name/PublicHeader.h"
```

---

## Disable SPM per-project vs globally

| Scope          | Mechanism                                                                |
| -------------- | ------------------------------------------------------------------------ |
| Single project | `flutter: config: enable-swift-package-manager: false` in `pubspec.yaml` |
| All projects   | `flutter config --no-enable-swift-package-manager`                       |

Project-level opt-out takes precedence over the global flag.

---

## Official documentation

- App developers: https://docs.flutter.dev/packages-and-plugins/swift-package-manager/for-app-developers
- Plugin authors: https://docs.flutter.dev/packages-and-plugins/swift-package-manager/for-plugin-authors
