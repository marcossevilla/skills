# AGENTS.md

## Commands

Run `flutter pub get` once at the root: the repo is a Pub Workspace. Run
`dart analyze` from the root before every commit.

## Conventions

- Conventional Commits.
- Every package keeps 100% test coverage.

## Dates

All date helpers live in `app/packages/habit_dates`. Compare days with
`isSameDay`, never with `==` on `DateTime`.

## Admin dashboard

The dashboard only builds for web: `flutter run -d chrome` from
`packages/admin_dashboard`. It talks to the staging API unless
`--dart-define=ENV=production` is passed.

## Releasing the CLI

Bump `version` in `packages/habit_cli/pubspec.yaml`, add a `CHANGELOG.md`
entry, then run `dart pub publish --dry-run` from `packages/habit_cli`.
