# Reference

## Roles

Read every signal before picking a role. The packages that depend on it win
when signals disagree.

| Role              | Signals                                                                                                                         | Place                                        |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------- |
| App               | `publish_to: none`, `lib/main.dart` (or `lib/main_<flavor>.dart`), platform folders (`android/`, `ios/`, `web/`, `macos/`, ...) | `apps/`                                      |
| Server            | `publish_to: none`, `bin/server.dart`, `routes/` (Dart Frog), a `Dockerfile`, no dependents                                     | `apps/`                                      |
| Site              | an app with only `web/`, or a docs generator config, no dependents                                                              | `apps/`, or `sites/` when there are several  |
| Published CLI     | `bin/` or `executables:`, no `publish_to: none`                                                                                 | `packages/`                                  |
| Internal CLI      | `bin/` or `executables:`, `publish_to: none`                                                                                    | `apps/`, or `clis/` when there are several   |
| Library           | `lib/` without an entrypoint, depended on by another package or published                                                       | `packages/`                                  |
| Plugin family     | `flutter: plugin:` in the pubspec, names ending in `_platform_interface`, `_web`, `_android`, `_ios`, ...                       | `packages/<plugin>/`                         |
| Example           | folder named `example/` or `examples/`, depends on the package it shows                                                         | next to that package, or `examples/`         |
| Lint or config    | `lib/*.yaml` with `analysis_options`, used as a dev dependency                                                                  | `packages/`, `tooling/`, or `tools/`         |
| Test package      | only `test/` or `integration_test/`, or used only as a dev dependency by tests                                                  | `tests/`, `e2e/`, or `packages/` when shared |
| Template or brick | `brick.yaml`, `__brick__/`, `{{` in file names                                                                                  | `templates/` or `bricks/`                    |
| Tool              | `publish_to: none`, scripts for the repo itself (release, codegen)                                                              | `tool/` or `tools/`                          |
| App-only package  | library with exactly one dependent, which is an app                                                                             | inside that app, until a second user appears |

A Flutter app always has `publish_to: none` and usually no dependents. A
library can also have `publish_to: none`: dependents make it a library.

## Layouts

Apps and shared packages:

```
.
├── apps/
│   ├── mobile/
│   └── admin/
├── packages/
│   ├── api_client/
│   ├── design_system/
│   └── habit_cli/          # published CLI
├── tool/
└── pubspec.yaml            # workspace root
```

Library-only:

```
.
├── packages/
│   ├── bloc/
│   ├── flutter_bloc/
│   └── bloc_test/
├── examples/
└── pubspec.yaml
```

Plugin family:

```
packages/
└── firebase_auth/
    ├── firebase_auth/
    ├── firebase_auth_platform_interface/
    └── firebase_auth_web/
```

Layers:

```
packages/
├── core/
│   ├── data/
│   └── ui/
└── feature/
    ├── onboarding/
    └── settings/
```

App-only package kept inside its app:

```
apps/
└── mobile/
    ├── lib/
    └── packages/
        └── onboarding_flow/   # only apps/mobile uses it
```

## Pub Workspace

Needs Dart 3.6 or later in every member. Globs in `workspace:` need Dart
3.11; on older SDKs, list each path.

Root `pubspec.yaml`:

```yaml
name: habits_workspace
publish_to: none
environment:
  sdk: ^3.6.0
workspace:
  - apps/mobile
  - packages/api_client
  - packages/design_system
```

Each member's `pubspec.yaml` adds:

```yaml
resolution: workspace
```

Then remove each member's `pubspec.lock` and `pubspec_overrides.yaml` (Melos
writes those), run `dart pub get` once at the root, and add the root
`pubspec.lock` to git for repos that ship apps. A member's own `.dart_tool/`
is no longer used.

Pros: one `pub get`, one resolution, so every package sees the same versions,
and the analyzer opens the whole repo as one context. Cons: every member must
accept the same dependency versions, and a package published from the repo is
tested against the workspace's versions, not the lowest ones it allows.

Melos 7 reads its config from a `melos:` key in the root `pubspec.yaml` and
requires a workspace. Moving from `melos.yaml` means moving `scripts:` and
`command:` there, and dropping `packages:` in favour of `workspace:`.

## Shared dependency versions

Melos (3.2 and later), in `melos.yaml` or under `melos:` in the root pubspec:

```yaml
command:
  bootstrap:
    dependencies:
      equatable: ^2.0.7
    dev_dependencies:
      very_good_analysis: ^9.0.0
```

`melos bootstrap` writes these constraints into every member that already
depends on the package.

## What a move touches

Search for the old path and the old relative paths before and after moving:

```sh
rg -n -F 'apps/mobile/packages/date_utils' .
rg -n --glob '**/pubspec.yaml' 'path:'
rg -n --type dart "import '\.\./"
```

- `path:` dependencies in every pubspec that points at the moved package, and
  in the moved package's own pubspec (its relative paths change too)
- the root `workspace:` list, Melos `packages:` and `ignore:` globs
- `dependency_overrides` and `pubspec_overrides.yaml`
- relative imports, `part` and `export` paths that leave the package folder
- `analysis_options.yaml` `include:` with a relative path
- `.github/workflows/*`: `paths:` filters, `working-directory:`,
  `defaults.run.working-directory`, matrix entries, and reusable workflow
  inputs such as `working_directory`
- `.github/dependabot.yaml` `directory:` entries
- `codecov.yml`, `.gitignore`, `.gitattributes`, `CODEOWNERS`
- scripts in `tool/`, Melos `scripts:`, `Makefile`, `.vscode/launch.json`
- the package's `repository:` or `homepage:` URL when it is published
- README and docs links

Verify, in every package the change touched:

```sh
dart pub get          # or flutter pub get, or melos bootstrap
dart analyze
dart test             # or flutter test
```
