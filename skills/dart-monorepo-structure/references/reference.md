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

## Memory files

Before: one root file carries every package's rules.

```
AGENTS.md
├── Commands             # repo-wide
├── Conventions          # repo-wide
├── Admin dashboard      # only packages/admin_dashboard
└── Releasing the CLI    # only packages/habit_cli
```

After: the root keeps what holds everywhere and points at the rest.

```
AGENTS.md
├── Commands
├── Conventions
└── Packages             # links to the files below
apps/admin_dashboard/AGENTS.md
└── Admin dashboard
packages/habit_cli/AGENTS.md
└── Releasing the CLI
```

The root's package list stays short:

```markdown
## Packages

Packages with their own rules have an `AGENTS.md`; read it before changing
the package:

- [apps/admin_dashboard](apps/admin_dashboard/AGENTS.md)
- [packages/habit_cli](packages/habit_cli/AGENTS.md)
```

Pair each package file the way the root is paired: a `CLAUDE.md` symlink to
`AGENTS.md`, or a `CLAUDE.md` holding `@AGENTS.md`. Claude Code reads only
`CLAUDE.md`, and loads a nested one when it works on files in that folder.

What belongs where:

| Root file                                     | Package file                                       |
| --------------------------------------------- | -------------------------------------------------- |
| Layout, and where new packages go             | Its commands, flavors, and entrypoints             |
| Tooling: workspace, Melos, fvm, CI            | Its release or publish steps                       |
| Repo-wide conventions (commits, lints, tests) | Generated code, platform setup, quirks only it has |
| The list of package files                     | Rules for its own folders (`lib/src/...`)          |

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
- memory files (`AGENTS.md`, `CLAUDE.md`, ...) that name the old path, and
  sections about the moved package left in the root or the app's file

Verify, in every package the change touched:

```sh
dart pub get          # or flutter pub get, or melos bootstrap
dart analyze
dart test             # or flutter test
```
