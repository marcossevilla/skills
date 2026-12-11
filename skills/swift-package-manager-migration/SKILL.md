---
name: swift-package-manager-migration
description: >-
  Step-by-step guide for migrating Flutter apps and plugins from CocoaPods to
  Swift Package Manager. Use when enabling Swift Package Manager support in a
  Flutter app, migrating a Flutter plugin to add Swift Package Manager support
  alongside CocoaPods, updating Package.swift, or troubleshooting SPM
  integration issues.
license: MIT
compatibility: Flutter apps and plugins targeting iOS or macOS.
---

# Swift Package Manager Migration

Swift Package Manager (SPM) is Apple's native dependency manager. Flutter supports it as an alternative to CocoaPods. The two paths here are different in scope: **app developers** run a single command and let Flutter migrate the project automatically; **plugin authors** restructure source files and add a `Package.swift` so their plugin works with both managers simultaneously.

## Determine which path applies

- **App developer** — you own a Flutter app and want to stop using CocoaPods for its iOS/macOS build.
- **Plugin author** — you maintain a Flutter plugin and want to add SPM support without dropping CocoaPods.

---

## Path 1: App developers

### Prerequisites

- Flutter 3.24 or higher (`flutter --version`)
- All plugins the app depends on must already support SPM, or Flutter must be able to fall back to CocoaPods for those that don't

### Enable SPM globally

```sh
flutter config --enable-swift-package-manager
```

### Automatic migration

Run the app — Flutter migrates the Xcode project on first run:

```sh
flutter run          # iOS
flutter run -d macos # macOS
```

Look for this in the output:

```
Adding Swift Package Manager integration...
```

Flutter modifies:

- `ios/Runner.xcodeproj/project.pbxproj`
- `ios/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme`

### Manual migration (if automatic fails)

A failed automatic migration is a Flutter bug. Before the manual steps change them, save the error output and copies of `ios/Runner.xcodeproj/project.pbxproj` and `ios/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme`, and tell the user they can report it at https://github.com/flutter/flutter/issues/new?template=2_bug.yml with those files. Don't file the issue yourself: it is public, and the project files can name private targets and paths. Then follow these steps.

**Step 1 — Add FlutterGeneratedPluginSwiftPackage**

1. Open `ios/Runner.xcworkspace` in Xcode.
2. Select the project in the navigator. Go to **Package Dependencies**.
3. Click **+** then **Add Local...**
4. Navigate to `ios/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage` and add it.
5. In **Frameworks, Libraries, and Embedded Content** for the `Runner` target, confirm `FlutterGeneratedPluginSwiftPackage` is listed.

**Step 2 — Add the pre-action build script**

Repeat for each scheme/flavor:

1. **Product > Scheme > Edit Scheme**
2. Expand **Build** and select **Pre-actions**.
3. Click **+** > **New Run Script Action**.
4. Set **Provide build settings from** to `Runner`.
5. Paste the script:

```sh
"$FLUTTER_ROOT/packages/flutter_tools/bin/xcode_backend.sh" prepare
```

**Step 3 — Verify**

```sh
flutter run
```

Confirm **Run Prepare Flutter Framework Script** runs as a pre-action and `FlutterGeneratedPluginSwiftPackage` appears as a target dependency.

### Handle minimum OS version errors

If a plugin requires a higher OS version than the project target:

```
Target Integrity: The package product 'plugin_name_ios' requires minimum platform version 14.0
```

1. Increase **Minimum Deployments** in the Xcode target.
2. Regenerate config:

```sh
flutter build ios --config-only      # iOS
flutter build macos --config-only    # macOS
```

### Opt out for a single project

In `pubspec.yaml`:

```yaml
flutter:
  config:
    enable-swift-package-manager: false
```

### Opt out globally

```sh
flutter config --no-enable-swift-package-manager
```

### Remove SPM integration entirely

```sh
flutter config --no-enable-swift-package-manager
flutter clean
```

Then in Xcode:

1. **Package Dependencies** — remove `FlutterGeneratedPluginSwiftPackage`.
2. **Frameworks, Libraries, and Embedded Content** — remove `FlutterGeneratedPluginSwiftPackage`.
3. **Product > Scheme > Edit Scheme > Build > Pre-actions** — delete **Run Prepare Flutter Framework Script**.

### Known limitations

- Add-to-app scenarios are not supported ([flutter#146957](https://github.com/flutter/flutter/issues/146957)).
- Flutter falls back to CocoaPods for plugins that don't support SPM yet.
- Ruby and CocoaPods are no longer needed once all dependencies support SPM.

---

## Path 2: Plugin authors

Plugins must support **both** SPM and CocoaPods during the ecosystem transition. Keep the `.podspec` and add a `Package.swift` alongside the restructured sources.

### Prerequisites

- Flutter 3.41.0 or higher
- Dart 3.11.0 or higher
- Swift 5.9 or higher (required by SPM)

### Update `pubspec.yaml`

```yaml
environment:
  sdk: ^3.11.0
  flutter: ">=3.41.0"
```

### Directory structure

Create a nested source directory under the platform folder. The folder name must match the package name in `Package.swift`.

```
plugin_name/
└── ios/                                          # or macos/ or darwin/
    ├── plugin_name/                              # SPM package root
    │   ├── Package.swift
    │   └── Sources/
    │       └── plugin_name/
    │           ├── [Swift or ObjC source files]
    │           ├── include/plugin_name/          # ObjC only
    │           │   ├── .gitkeep
    │           │   └── [public headers (.h)]
    │           └── PrivacyInfo.xcprivacy         # if used
    └── plugin_name.podspec                       # keep for CocoaPods
```

Create the directories:

```sh
# Swift plugin
mkdir -p ios/plugin_name/Sources/plugin_name

# Objective-C plugin (also needs public headers directory)
mkdir -p ios/plugin_name/Sources/plugin_name/include/plugin_name
touch ios/plugin_name/Sources/plugin_name/include/plugin_name/.gitkeep
```

### `Package.swift` — Swift plugin

```swift
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "plugin_name",
    platforms: [
        .iOS("13.0"),
        .macOS("10.15"),
    ],
    products: [
        // If plugin_name contains underscores, use hyphens in the library name.
        .library(name: "plugin-name", targets: ["plugin_name"]),
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
    ],
    targets: [
        .target(
            name: "plugin_name",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
            ],
            resources: [
                // .process("PrivacyInfo.xcprivacy"),
            ]
        ),
    ]
)
```

### `Package.swift` — Objective-C plugin

```swift
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "plugin_name",
    platforms: [
        .iOS("13.0"),
        .macOS("10.15"),
    ],
    products: [
        .library(name: "plugin-name", targets: ["plugin_name"]),
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
    ],
    targets: [
        .target(
            name: "plugin_name",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
            ],
            resources: [
                // .process("PrivacyInfo.xcprivacy"),
            ],
            cSettings: [
                .headerSearchPath("include/plugin_name"),
            ]
        ),
    ]
)
```

### Move source files

**Swift:**

```sh
mv ios/Classes/* ios/plugin_name/Sources/plugin_name/
mv ios/Assets/* ios/plugin_name/Sources/plugin_name/ 2>/dev/null || true
mv ios/Resources/* ios/plugin_name/Sources/plugin_name/ 2>/dev/null || true
```

**Objective-C:**

```sh
mv ios/Classes/*.h ios/plugin_name/Sources/plugin_name/include/plugin_name/
mv ios/Classes/* ios/plugin_name/Sources/plugin_name/
mv ios/Assets/* ios/plugin_name/Sources/plugin_name/ 2>/dev/null || true
```

### Move PrivacyInfo (if used)

```sh
mv ios/Resources/PrivacyInfo.xcprivacy ios/plugin_name/Sources/plugin_name/
```

Then uncomment the resource in `Package.swift`:

```swift
resources: [
    .process("PrivacyInfo.xcprivacy"),
]
```

### Update import paths (Objective-C only)

All `#import` statements in `.m` files must use the new path relative to the headers directory:

```objc
// Before
#import "PublicHeaderFile.h"

// After
#import "include/plugin_name/PublicHeaderFile.h"
```

### Update bundle loading for resources

**Swift:**

```swift
#if SWIFT_PACKAGE
    let url = Bundle.module.url(forResource: "image", withExtension: "jpg")
#else
    let url = Bundle(for: Self.self).url(forResource: "image", withExtension: "jpg")
#endif
```

**Objective-C:**

```objc
#if SWIFT_PACKAGE
    NSBundle *bundle = SWIFTPM_MODULE_BUNDLE;
#else
    NSBundle *bundle = [NSBundle bundleForClass:[self class]];
#endif
NSURL *url = [bundle URLForResource:@"image" withExtension:@"jpg"];
```

### Update Pigeon output paths (if used)

In `pigeons/messages.dart`:

```dart
// Swift
swiftOut: 'ios/plugin_name/Sources/plugin_name/messages.g.swift',

// Objective-C
objcHeaderOut: 'ios/plugin_name/Sources/plugin_name/include/plugin_name/messages.g.h',
objcSourceOut: 'ios/plugin_name/Sources/plugin_name/messages.g.m',
objcOptions: ObjcOptions(
  headerIncludePath: './include/plugin_name/messages.g.h',
),
```

### Update the CocoaPods `.podspec`

Point `source_files` and headers at the new paths:

```ruby
# Before
s.source_files = 'Classes/**/*.swift'
s.public_header_files = 'Classes/**/*.h'
s.resource_bundles = {'plugin_name_privacy' => ['Resources/PrivacyInfo.xcprivacy']}

# After
s.source_files = 'plugin_name/Sources/plugin_name/**/*.{h,m,swift}'
s.public_header_files = 'plugin_name/Sources/plugin_name/include/**/*.h'
s.resource_bundles = {'plugin_name_privacy' => ['plugin_name/Sources/plugin_name/PrivacyInfo.xcprivacy']}
```

### Update `.gitignore`

```gitignore
.build/
.swiftpm/
```

If using Objective-C include directories, also add:

```gitignore
!.gitkeep
```

### Remove modulemap (Objective-C, if present)

CocoaPods may have generated a modulemap. Exclude it from the SPM target:

```swift
.target(
    name: "plugin_name",
    exclude: [
        "include/cocoapods_plugin_name.modulemap",
        "include/plugin_name-umbrella.h",
    ],
    ...
)
```

For test backward compatibility:

```objc
#if __has_include(<plugin_name/plugin_name-umbrella.h>)
  @import plugin_name.Test;
#endif
```

### Update unit tests

If the plugin has XCTests:

1. Remove CocoaPods test dependencies from the `Podfile`.
2. Run `pod install`.
3. Open `example/ios/Runner.xcworkspace` in Xcode.
4. Go to **Package Dependencies** and click **+** to add test-only packages (e.g., OCMock).
5. Ensure the packages are added to the `RunnerTests` target.
6. If the plugin uses `.dynamic` linking, add the plugin to **RunnerTests > Link Binary With Libraries**.
7. Run **Product > Test**.

---

## Unified `darwin/` folder (iOS + macOS shared implementation)

Some plugins share a single native implementation across iOS and macOS using a `darwin/` directory instead of separate `ios/` and `macos/` folders. The SPM structure and steps are the same as Path 2, with `darwin/` as the root and both platforms declared in `Package.swift`.

### Directory structure

```
plugin_name/
└── darwin/
    ├── plugin_name/
    │   ├── Package.swift
    │   └── Sources/
    │       └── plugin_name/
    │           ├── [Swift or ObjC source files]
    │           ├── include/plugin_name/    # ObjC only
    │           │   ├── .gitkeep
    │           │   └── [public headers]
    │           └── PrivacyInfo.xcprivacy  # if used
    └── plugin_name.podspec
```

### `Package.swift` for `darwin/`

Both platforms are declared in a single package. Flutter provides `FlutterFramework` at `darwin/FlutterFramework/`, so the relative path is the same as the platform-specific case.

```swift
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "plugin_name",
    platforms: [
        .iOS("13.0"),
        .macOS("10.15"),
    ],
    products: [
        .library(name: "plugin-name", targets: ["plugin_name"]),
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
    ],
    targets: [
        .target(
            name: "plugin_name",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
            ],
            resources: [
                // .process("PrivacyInfo.xcprivacy"),
            ]
        ),
    ]
)
```

All other steps from Path 2 apply with `darwin/` substituted for `ios/` — file moves, import path updates, podspec source paths, Pigeon output paths, and `.gitignore` entries.

---

## Verification

Always test both package managers before opening a PR.

**CocoaPods:**

```sh
flutter config --no-enable-swift-package-manager
cd example/
flutter run
cd ..
pod lib lint ios/plugin_name.podspec --configuration=Debug --skip-tests --use-modular-headers --use-libraries
```

**Swift Package Manager:**

```sh
flutter config --enable-swift-package-manager
cd example/
flutter run
# Confirm "Package Dependencies" appears in the Xcode Project Navigator
```

---

For version requirements, common errors, header conventions, and official documentation links, see [reference.md](reference.md).
