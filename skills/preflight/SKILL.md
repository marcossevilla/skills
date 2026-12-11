---
name: preflight
description: >-
  Runs a pre-release check on a Flutter app and reports what would embarrass
  you in the App Store or Play Store: a leaked key, a production build
  pointing at staging, a missing permission string, a version that wasn't
  bumped, a debug-signed release, a placeholder icon, a missing translation.
  Each check reports OK, WARN, or FAIL with a fix. Works with apps from
  `flutter create` and prefers the Very Good CLI layout (flavors, Very Good
  Analysis, 100% coverage). Use when the user is about to cut a release, asks
  "are we ready to ship?", wants a launch or release checklist, or mentions
  preflight for a Flutter app. Don't use for Dart packages, CLIs, or
  non-Flutter projects.
license: MIT
compatibility: >-
  A Flutter app created with `very_good create flutter_app` or
  `flutter create`. Needs Flutter, git, and rg. Very Good CLI is used when
  installed.
allowed-tools: Bash Read Edit
---

# Preflight

Check a Flutter app before a store release and report every problem in one
pass. This adapts [preflight.sh](https://preflight.sh), which only checks web
projects, to mobile apps. Don't install or run the `preflight` CLI.

The checks work for any app from `flutter create`, and they know the
[Very Good CLI](https://cli.vgv.dev) layout (`very_good create flutter_app`).
When the app uses that layout, the checks hold it to VGV practices. When it
doesn't, the report ends with tips for adopting them.

Read [reference.md](reference.md) for the layout defaults, permission map,
network packages, and secret patterns the checks use.

## Rules

- **Report first.** Run every check, print the report, then offer fixes.
  Don't change files while checking.
- **Fix only what the user approves**, and only mechanical items (see
  [Step 5](#step-5-offer-fixes)).
- **Never change** signing config, keystores, version numbers, bundle or
  application IDs, or production endpoints and keys. Report them; the user
  decides.
- **Never print a secret.** Report the file, line, and kind of secret only.
- **Use `fvm`.** When the project has `.fvmrc`, run `fvm flutter` and
  `fvm dart` instead of `flutter` and `dart`.
- **Check tracked files.** Scan what `git ls-files` lists, so ignored files
  (`key.properties`, local `.env` files) don't raise false alarms. Treat a
  sensitive file that is tracked as a FAIL.

## Step 1: Scope the run

1. **Detect the layout** with the
   [layout table](reference.md#layouts):
   - **Very Good CLI:** `lib/main_production.dart` exists and the Android
     build declares `development`, `staging`, and `production` flavors.
   - **Flutter create:** anything else with `lib/main.dart`. If it declares
     its own flavors, ask which flavor and entry point ship to the stores.

   Then set the three values every check below uses:

   | Value             | Very Good CLI                                     | Flutter create                             |
   | ----------------- | ------------------------------------------------- | ------------------------------------------ |
   | Production target | `lib/main_production.dart`                        | `lib/main.dart`, or the one the user named |
   | Production flavor | `production`                                      | none, or the one the user named            |
   | Build flags       | `--flavor production -t lib/main_production.dart` | none, or `--flavor <name> -t <target>`     |

2. List the platforms: `android/`, `ios/`, `web/`.
3. If `web/` exists, **ask** whether this release ships web. Skip the web
   checks unless the user says yes.
4. If the app has nested packages (`packages/`, or a `workspace:` key in
   `pubspec.yaml`), run the code checks in each one.
5. Find the last release to compare against: the newest tag
   (`git describe --tags --abbrev=0`). If there are no tags, ask the user
   which commit or version the last release was.
6. **Ask** whether to run release builds (Step 3, check 31). They take
   minutes, and the iOS one needs Xcode.
7. Check whether Very Good CLI is installed (`command -v very_good`). Use it
   where a check says so; otherwise use the fallback.

## Step 2: Severity

| Result | Meaning                                                                  |
| ------ | ------------------------------------------------------------------------ |
| `FAIL` | Breaks the release, gets it rejected, or leaks something. Fix first.     |
| `WARN` | Ships, but looks bad or needs a person to decide. Check before shipping. |
| `OK`   | Passed. List it in one line.                                             |
| `SKIP` | Doesn't apply (platform missing, web not shipping). Say why in one line. |

## Step 3: Run the checks

Run independent commands in parallel. For each check, keep the evidence
(`file:line`, command output) for the report.

**Unchanged template files.** Several checks look for files nobody replaced
since the project was created. A file is the original when
`git log --oneline -- <file> | wc -l` prints `1`. For a `flutter create` app
you can also compare hashes against a fresh `flutter create` in a temporary
folder.

### Code

1. **Analysis.** `flutter analyze`. Any error or warning: FAIL. Infos only:
   WARN. Very Good CLI apps: also FAIL if `analysis_options.yaml` no longer
   includes `package:very_good_analysis`.
2. **Format.** `dart format --output=none --set-exit-if-changed lib test`.
   Changed files: WARN.
3. **Tests and coverage.** Very Good CLI apps:
   `very_good test --recursive --min-coverage 100 --show-uncovered`.
   Coverage under 100%: WARN, with the uncovered files. Other apps:
   `very_good test --coverage` when installed, else
   `flutter test --coverage`; report the coverage without a threshold. No
   `test/` folder: WARN. Failing tests: FAIL.
4. **Debug leftovers.** Search `lib/` for `print(`, `debugPrint(`,
   `debugger(`, `debugPaintSizeEnabled = true`,
   `showPerformanceOverlay: true`, and `debugShowCheckedModeBanner: true`.
   Any hit: WARN, with `file:line`. `log()` from `dart:developer` is fine.
5. **Leftover TODOs.** `rg -n 'TODO|FIXME|HACK' lib android/app/src ios/Runner`
   plus the Android app build file. Any hit: WARN. Both templates leave
   TODOs in `android/app/build.gradle.kts`; each one marks a release setting
   nobody set.
6. **Template leftovers.** WARN for each sample left in the app: the counter
   (`lib/counter/` in Very Good CLI apps; `MyHomePage` and
   `_incrementCounter` in `flutter create` apps), the default `README.md`,
   and the default `description` in `pubspec.yaml` (`A new Flutter project.`
   for `flutter create`).

### Release identity

7. **Version bump.** Compare `version:` in `pubspec.yaml` with the last
   release from Step 1. FAIL if the build number (after `+`) didn't
   increase; stores reject a reused build number. WARN if the version name
   didn't change. Don't change the version; report it.
8. **Application ID.** FAIL if `applicationId` in the Android app build file
   or `PRODUCT_BUNDLE_IDENTIFIER` in `ios/Runner.xcodeproj/project.pbxproj`
   starts with `com.example`. Very Good CLI apps: FAIL if the production
   flavor has a non-empty `applicationIdSuffix` or the production bundle ID
   ends in `.dev` or `.stg`.
9. **App name.** The name under the icon must be the store name. Very Good
   CLI apps: FAIL if the production `manifestPlaceholders["appName"]`
   (Android) or production `FLAVOR_APP_NAME` (iOS) contains `[DEV]` or
   `[STG]`. `flutter create` apps: WARN if `android:label` in the main
   manifest or `CFBundleDisplayName` in `Info.plist` is still the package
   name (`my_app`) or its title-cased form (`My App`) and the user didn't
   choose it.
10. **App icons.** Missing icon: FAIL. Icon unchanged since creation: WARN,
    it is still the Very Good or Flutter placeholder.
    - Very Good CLI apps: Android launcher icons in
      `android/app/src/main/res/`, `src/development/res/`, and
      `src/staging/res/`; iOS `AppIcon`, `AppIcon-dev`, and `AppIcon-stg`
      (under `ios/Runner/AppIcons/` or `Assets.xcassets`), with the
      production configurations set to
      `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`.
    - `flutter create` apps: `android/app/src/main/res/mipmap-*/ic_launcher.png`
      and `ios/Runner/Assets.xcassets/AppIcon.appiconset/`.
11. **Splash screen.** WARN if `ios/Runner/Base.lproj/LaunchScreen.storyboard`
    and `android/app/src/main/res/drawable*/launch_background.xml` are still
    the template originals.

### Signing

12. **Android release signing.** `buildTypes.release` must use a release
    `signingConfig`: FAIL if it uses `debug`. `flutter create` sets debug
    signing for release, so a new app fails this until someone sets it up;
    the Very Good CLI template already reads a keystore. Report how the
    keystore is provided (`key.properties` or `ANDROID_KEYSTORE_*`
    variables) without reading values.
13. **Signing files in git.** `git ls-files` matching `*.jks`, `*.keystore`,
    `key.properties`, `*.p12`, `*.p8`, `*.mobileprovision`, or `*.cer`:
    FAIL. Then check `android/.gitignore` ignores `key.properties` and
    `*.jks`: WARN if not.
14. **iOS signing.** WARN if the Release configuration (the production one,
    with flavors) has no `DEVELOPMENT_TEAM`. Report `CODE_SIGN_STYLE`; don't
    change it.
15. **Release hardening.** FAIL if `android:debuggable="true"` is in
    `android/app/src/main/AndroidManifest.xml`. WARN if
    `android:usesCleartextTraffic="true"` is there. Very Good CLI apps: WARN
    if `isMinifyEnabled` is no longer true for release.

### Permissions and platform config

16. **Internet on Android.** Both templates declare `INTERNET` only in the
    `debug` and `profile` manifests, so a release build has no network unless
    `src/main/AndroidManifest.xml` declares it. If the app uses the network
    ([network packages](reference.md#network-packages)) and the main
    manifest lacks
    `<uses-permission android:name="android.permission.INTERNET"/>`: FAIL.
    This bug works in every debug run and breaks only in the store build.
17. **iOS usage strings.** For each dependency in the
    [permission map](reference.md#permission-map), the matching
    `NS*UsageDescription` keys must be in `ios/Runner/Info.plist` with a real
    sentence. Missing key: FAIL (the app crashes when it asks). Empty, `TODO`,
    or placeholder text: FAIL (App Review rejects it). A usage key with no
    dependency that needs it: WARN.
18. **Android permissions.** Same map against `<uses-permission>` in the main
    manifest. Missing: FAIL. Declared but unused, or a sensitive one
    (`READ_SMS`, `MANAGE_EXTERNAL_STORAGE`, `ACCESS_BACKGROUND_LOCATION`,
    `QUERY_ALL_PACKAGES`): WARN, since Play asks for a justification.
19. **Privacy manifest.** WARN if `ios/Runner/PrivacyInfo.xcprivacy` is
    missing. Apple requires it for apps that use required-reason APIs, and
    many plugins do.
20. **iOS locales.** Every locale in the ARB folder (`arb-dir` in
    `l10n.yaml`) must be in `CFBundleLocalizations` in
    `ios/Runner/Info.plist`: WARN if one is missing. iOS won't offer a
    locale that isn't listed there. No `l10n.yaml`: SKIP.

### Production config

21. **Production points at production.** Read the production target and
    every file it pulls config from (`bootstrap.dart`, config or environment
    classes, `--dart-define-from-file` JSON files). FAIL on `localhost`,
    `127.0.0.1`, `10.0.2.2`, `ngrok`, or a host or project ID containing
    `dev`, `stg`, `staging`, or `test`. Report the line; don't change it.
22. **Environment keys.** If the app reads config per environment (`.env.*`
    files, `envied`, `flutter_dotenv`, or `--dart-define-from-file`), list
    the keys each one defines. A key that another environment has and
    production lacks: FAIL. A tracked file that holds real values: FAIL (see
    check 25).
23. **Firebase per environment.** If the app uses Firebase with more than
    one environment, production needs its own `google-services.json` (for
    Very Good CLI apps, `android/app/src/production/`) and
    `GoogleService-Info.plist`, and its `project_id` must differ from the
    development one. Missing or shared: FAIL. Same for FlutterFire's
    `firebase_options*.dart` files.
24. **Crash reporting is started.** If `pubspec.yaml` depends on
    `sentry_flutter`, `firebase_crashlytics`, or another crash reporter, it
    must be started before `runApp` (`bootstrap.dart` in Very Good CLI apps)
    and `FlutterError.onError` must send errors to it: FAIL if declared but
    never started. No crash reporter at all: WARN, nobody will see
    production crashes.

### Secrets and dependencies

25. **Secrets scan.** Search tracked files with the
    [secret patterns](reference.md#secret-patterns). Use
    `gitleaks detect --no-git --redact` instead when it is installed. A live
    secret: FAIL. Firebase and Google Maps client keys in platform config
    files are public by design: WARN, and remind the user to restrict them in
    the console.
26. **Lock file.** Apps commit `pubspec.lock`: FAIL if it isn't tracked.
27. **Dependency sources.** WARN on `dependency_overrides`, and on `git:` or
    `path:` dependencies that point outside the repo.
28. **Discontinued packages.** `flutter pub outdated --json`: WARN for each
    package marked discontinued.
29. **Licenses.**
    `very_good packages check licenses --forbidden=GPL-2.0,GPL-3.0,AGPL-3.0,LGPL-2.1,LGPL-3.0`.
    A forbidden license: FAIL. A license it can't read: WARN. Without Very
    Good CLI: SKIP, and suggest installing it.
30. **Missing translations.** If the app has `l10n.yaml`:
    `flutter gen-l10n --untranslated-messages-file=build/untranslated.json`.
    Untranslated keys: FAIL. Also search `lib/` for hardcoded user-facing
    strings (`Text('`, `Text("`, `title: '`) outside the l10n folder: WARN.
    No `l10n.yaml`: SKIP the first part.

### Release builds (only if the user agreed in Step 1)

31. **Release builds.** `flutter build appbundle --release <build flags>`
    and `flutter build ios --release --no-codesign <build flags>`, using the
    build flags from Step 1. A failed build: FAIL, with the first error.

### Web (only if the user said this release ships web)

32. **Page metadata.** In `web/index.html`: a real `<title>` (not the
    package name), a `<meta name="description">` that isn't
    `A new Flutter project.` or another template text, `og:title`,
    `og:description`, `og:image`, and `twitter:card`. Missing: WARN.
33. **Manifest and icons.** `web/manifest.json` `name`, `short_name`, and
    `description` aren't template defaults; `web/favicon.png` and
    `web/icons/` aren't the originals. WARN otherwise.
34. **Hosting.** `<base href="$FLUTTER_BASE_HREF">` is present, and the
    release command sets `--base-href` when the app isn't served from `/`.
    WARN otherwise. If release builds were approved, also run
    `flutter build web --release -t <production target>`.

## Step 4: Report

Group results by section, FAILs first in each section. One line per OK or
SKIP; detail only for WARN and FAIL. An illustrative report:

```
✈ Preflight: my_app 1.4.0+23 (last release: v1.3.2, 1.3.2+22)
  Layout: Very Good CLI · flavor: production · target: lib/main_production.dart

RELEASE IDENTITY
  ✗ FAIL  App name
          production FLAVOR_APP_NAME is "[STG] My App" (ios/Runner.xcodeproj/project.pbxproj:512)
          → Set it to "My App" for Debug-, Profile-, and Release-production
  ⚠ WARN  App icons
          AppIcon.icon is unchanged since project creation (Very Good placeholder)
          → Replace ios/Runner/AppIcons/AppIcon.icon with the real icon
  ✓ OK    Version bump
  ✓ OK    Application ID

PERMISSIONS
  ✗ FAIL  Internet on Android
          depends on dio, but android/app/src/main/AndroidManifest.xml has no INTERNET permission
          → Add <uses-permission android:name="android.permission.INTERNET"/>

WEB
  – SKIP  Page metadata (web not shipping in this release)

Summary: 2 FAIL, 1 WARN, 27 OK, 4 SKIP. Not ready to ship.
```

End with one verdict: **Not ready to ship** (any FAIL), **Ready, with
warnings to review** (WARNs only), or **Ready to ship**.

### Very Good tips (`flutter create` apps only)

After the verdict, add a short **Very Good tips** section for each of these
the app lacks. They are suggestions, not WARNs, and never change the
verdict:

- **Flavors:** separate development, staging, and production builds, so
  testers never touch production data. `very_good create flutter_app`
  generates them, with their own app IDs, names, and icons.
- **Very Good Analysis:** replace `flutter_lints` with `very_good_analysis`
  for stricter lints.
- **100% coverage:** `very_good test --min-coverage 100` in CI.
- **License checks:** `very_good packages check licenses` in CI.

## Step 5: Offer fixes

List the fixable items by number and ask which to apply. Only these are
fixable:

- Run `dart format lib test`
- Remove `print` and `debugPrint` calls, or swap them for `log()`
- Add the `INTERNET` permission to the main Android manifest
- Add missing locales to `CFBundleLocalizations`
- Add missing keys to `.gitignore`, and untrack files with
  `git rm --cached` (tell the user to rotate any secret that was committed;
  untracking doesn't remove it from history)
- Add missing translation keys, with text from the user. Never invent
  translations.
- Replace template text (`pubspec.yaml` description, web title, meta tags,
  manifest fields) with text from the user

Everything else (signing, versions, IDs, app names, production config,
icons, usage strings, removing the sample counter) needs a decision from the
user: give the exact change, and leave it to them.

After applying fixes, rerun the checks for the fixed items and print their
new results.
