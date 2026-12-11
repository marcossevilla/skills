---
name: release-please-setup
description: >-
  Step-by-step guide for setting up release-please to automate versioning,
  changelog generation, and GitHub releases in any repository — with a
  dedicated section for Dart/Flutter projects (pub.dev publishing included).
  Use this skill whenever the user asks how to automate releases, set up
  release-please, configure release PRs, automate CHANGELOG generation,
  bump versions automatically, publish to pub.dev on tag, or wire up
  Conventional Commits to a release pipeline. Also use it when the user
  mentions release-please-action, a release-please config or manifest file,
  or wants to understand how release PRs work.
license: MIT
compatibility: Any GitHub-hosted repository. Dart/Flutter section requires pub.dev access.
---

# Release Please Setup

This skill walks through setting up [`release-please`](https://github.com/googleapis/release-please)
to automate versioning, changelog generation, and GitHub releases using
[Conventional Commits](https://www.conventionalcommits.org/).

Read [reference.md](reference.md) for ready-to-copy config files and workflow templates.

---

## Required layout

Every setup uses this layout, for one package or many:

```text
.github/
├── release_please/
│   └── <component>/
│       ├── config.json
│       └── manifest.json
└── workflows/
    └── release.yaml
```

- Each component gets its own folder under `.github/release_please/`
  (underscore, not hyphen) with one `config.json` and one `manifest.json`.
  Name the folder after the component: `app`, `api`, `site`, or the package
  name.
- Never use root files such as `.release-please-config.json` or
  `.release-please-manifest.json`, flat files such as `app-config.json`, or
  one config that lists several components.
- Name the workflow `.github/workflows/release.yaml`, never
  `release-please.yaml`.
- Title every Release PR `chore(<component>): vX.Y.Z`, such as
  `chore(app): v1.2.0`. Set these on the package in each config:

```json
"component": "app",
"pull-request-title-pattern": "chore(${component}): v${version}",
"component-no-space": true
```

`${version}` has no `v`, so the pattern adds it.

---

## How it works

Release Please watches commits on your default branch. When it finds
"releasable units" (`feat:`, `fix:`, or breaking changes), it opens or
updates a **Release PR** that contains:

- An updated `CHANGELOG.md`
- A version bump in the relevant version file(s)
- A Git tag and GitHub Release when the PR is merged

You control _when_ a release ships by deciding when to merge the Release PR.
Nothing is published automatically until that merge happens.

---

## Commit conventions that drive releases

| Commit prefix                                     | SemVer bump | Example                               |
| ------------------------------------------------- | ----------- | ------------------------------------- |
| `fix:`                                            | PATCH       | `fix: handle null state in LoginBloc` |
| `feat:`                                           | MINOR       | `feat: add OAuth2 login flow`         |
| `feat!:` / `fix!:` / `BREAKING CHANGE:` in footer | MAJOR       | `feat!: remove deprecated API`        |
| `chore:`, `docs:`, `refactor:`, `test:`, `ci:`    | none        | `chore: bump dependencies`            |

> Only `feat`, `fix`, and `deps` commits are "releasable units." A PR
> containing only `chore` commits will not trigger a Release PR.

Use **squash-merge** for all PRs. This keeps a linear history and gives you
full control over the commit message that release-please reads. With squash
merges, the PR title becomes that commit message, so check it (step 6).

---

## Setup steps

### 1. Create the GitHub Actions workflow

Create `.github/workflows/release.yaml`:

```yaml
name: release

concurrency:
  group: release
  cancel-in-progress: false

on:
  push:
    branches:
      - main

permissions:
  contents: write
  issues: write
  pull-requests: write

jobs:
  release:
    runs-on: ubuntu-latest
    steps:
      - uses: googleapis/release-please-action@v5
        with:
          token: ${{ secrets.RELEASE_PLEASE_TOKEN || secrets.GITHUB_TOKEN }}
          config-file: .github/release_please/app/config.json
          manifest-file: .github/release_please/app/manifest.json
```

Replace `app` with the component name. Add one step per component (see
**Monorepo support**).

> **Token:** the workflow runs with the default `GITHUB_TOKEN`. GitHub
> doesn't start other workflows from what that token creates, so the checks
> don't run on the Release PR, and a workflow triggered by the release tag
> (like `pub_publish.yaml`) never starts. Set the `RELEASE_PLEASE_TOKEN`
> secret to a PAT when you need either one; publishing to pub.dev always
> does. See `reference.md` for the PAT permissions.

### 2. Create the config file

Create `.github/release_please/<component>/config.json`. See
`reference.md` for a general template and a Dart/Flutter-specific template.

The most important fields:

| Field                | Purpose                                                |
| -------------------- | ------------------------------------------------------ |
| `release-type`       | Strategy: `dart`, `node`, `simple`, etc.               |
| `changelog-path`     | Where to write the changelog (default: `CHANGELOG.md`) |
| `packages`           | The component's path; only one entry per config        |
| `changelog-sections` | Which commit types appear in the changelog             |

### 3. Create the manifest file

Create `.github/release_please/<component>/manifest.json` next to the
config. It tracks the last released version of that component only.
Release Please updates it automatically after each release. For a package
that was never released, start with `{}` (step 5).

```json
{
  ".": "0.1.0"
}
```

### 4. Enable PR creation in repository settings

Go to **Settings → Actions → General** and enable:

> "Allow GitHub Actions to create and approve pull requests"

Without this, the workflow will fail with a permissions error even if the
token has the right scopes.

### 5. Bootstrap (first-time only)

Without a starting point, release-please reads the whole history, and the
first Release PR lists every old `feat:` and `fix:`.

- **Already released:** set the last released version in the manifest, and
  set `bootstrap-sha` in the config to the full SHA of the commit **before**
  the first one the next changelog should include.
- **Never released:** leave the package out of the manifest (`{}`) and set
  `"initial-version": "0.1.0"` on the package, so the first release is
  `0.1.0`. A version in the manifest counts as released, so `"0.1.0"` there
  makes the first release `0.1.1` or `0.2.0`. Add `bootstrap-sha` too when
  the history is long.

```json
{
  "bootstrap-sha": "<full commit sha>",
  "packages": {
    ".": {
      "release-type": "dart",
      "initial-version": "0.1.0"
    }
  }
}
```

Once the first Release PR is merged, release-please ignores `bootstrap-sha`;
delete it.

### 6. Check PR titles

release-please skips a commit without a Conventional Commits type, with no
warning: `Update login flow` never reaches a release or the changelog.

- Add the `semantic_pull_request` workflow from `reference.md` and make it a
  required check in the branch rules.
- In **Settings → General → Pull Requests**, allow only squash merging and
  set its default message to **Pull request title**. Otherwise GitHub uses
  the commit title for a PR with one commit.

---

## Dart / Flutter projects

Dart packages use `release-type: dart`, which tells release-please to:

- Read and bump the version in the `pubspec.yaml` next to the package path
- Update `CHANGELOG.md`

It doesn't read `version-file`; the `pubspec.yaml` is the version file.

### Additional version file

If your package exposes a version constant (common in CLI tools), add it to
`extra-files` so release-please bumps it too:

```json
"extra-files": ["lib/src/version.dart"]
```

release-please only changes lines in an extra file that carry a marker, so
mark the line:

```dart
const packageVersion = '0.1.0'; // x-release-please-version
```

Without the marker the file never changes. To update several lines, wrap
them in `x-release-please-start-version` and `x-release-please-end`.

### Flutter apps

An app is often not at the package path: it lives in `packages/app` of a
workspace, while its changelog and tags belong to the whole repository. Use
`release-type: simple` and point a generic extra file at the app's
`pubspec.yaml`:

```json
{
  "packages": {
    ".": {
      "release-type": "simple",
      "initial-version": "0.1.0",
      "extra-files": [
        { "type": "generic", "path": "packages/app/pubspec.yaml" }
      ]
    }
  }
}
```

```yaml
# packages/app/pubspec.yaml
version: 0.1.0 # x-release-please-version
```

Keep `"type": "generic"`: a `.yaml` path given as a plain string also gets
the YAML updater, which rewrites the whole `pubspec.yaml` and drops its
comments, the marker included. The marker replaces the whole version,
`+build` included, so leave the build number out and pass it at build time
(`flutter build ipa --build-number=$BUILD_NUMBER`). release-please then only
owns the semver, and CI owns the build number.

### Automated pub.dev publishing

When the Release PR is merged, release-please creates a Git tag. You can
trigger a separate publish workflow on that tag:

```yaml
# .github/workflows/pub_publish.yaml
name: pub_publish

on:
  push:
    tags:
      - "v[0-9]+.[0-9]+.[0-9]+*"

jobs:
  publish:
    permissions:
      id-token: write # Required for OIDC authentication with pub.dev
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: dart-lang/setup-dart@v1
        with:
          sdk: stable
      - run: dart pub get
      - run: dart pub publish --force
```

> `dart pub publish --force` skips the interactive confirmation prompt.
> The `id-token: write` permission enables OIDC-based authentication with
> pub.dev — no stored credentials needed. You must configure pub.dev automated
> publishing for your package first (see the pub.dev publisher settings).
>
> pub.dev only publishes from a tag push, and a tag created with
> `GITHUB_TOKEN` starts no workflow, so set the `RELEASE_PLEASE_TOKEN`
> secret before the first release.

### Full Dart/Flutter config example

See `reference.md` → **Dart/Flutter config** for a complete
`config.json` modelled after Very Good CLI.

---

## Monorepo support

Give each package its own folder under `.github/release_please/`, with its
own config and manifest, and run one action step per component in
`release.yaml`. Each component then gets its own Release PR, changelog, and
`bootstrap-sha`, and a broken config only blocks its own component.

```text
.github/release_please/
├── app/
│   ├── config.json
│   └── manifest.json
└── api/
    ├── config.json
    └── manifest.json
```

- Give each component a distinct `component`, so the titles differ
  (`chore(app): v1.2.0`, `chore(api): v0.3.0`). release-please finds its own
  Release PRs by label and title, so two configs with the same title would
  claim each other's PRs.
- Add a label per component: `"label": "autorelease: pending,release: api"`.
- Set `"include-component-in-tag": true` so tags are prefixed (`api-v1.2.0`)
  and don't collide. Only a package published from a plain `v1.2.0` tag
  (like a pub.dev package at the root) keeps it `false`.
- Add each other component's folder to the root component's
  `exclude-paths`.
- Run one action step per config, in the same job:

```yaml
- name: 🏷️ Release Please (api)
  uses: googleapis/release-please-action@v5
  with:
    token: ${{ secrets.RELEASE_PLEASE_TOKEN || secrets.GITHUB_TOKEN }}
    config-file: .github/release_please/api/config.json
    manifest-file: .github/release_please/api/manifest.json
```

See `reference.md` → **Monorepo** for both configs.

### Which package a commit releases

release-please assigns a commit to every package whose folder it changes.
The scope doesn't count: `feat(my_other_package): …` that also edits
`lib/` releases both packages, and one that only edits `lib/` releases the
root package alone.

The root package (`.`) gets every commit, so list each sub-package in its
`exclude-paths`. A commit then counts for the root only when it changes a
file outside them.

Keep each PR inside one package when it should release only that package,
and add this rule to the repository's `AGENTS.md` or contributing guide so
people and agents scope their PRs by path.

---

## Check an existing setup

When the repository already uses release-please, compare it with this skill
before you answer, even when the question is about one failure. Report each
difference, not only the one in the error:

1. **Recent runs.** Read the failed step with
   `gh run list --workflow <file>` and `gh run view <id> --log-failed`.
2. **Layout.** Each component has
   `.github/release_please/<component>/config.json` and `manifest.json`
   (see **Required layout**). Move root files
   (`.release-please-config.json`), flat files (`app-config.json`), and a
   `.github/release-please/` folder there with `git mv`, split a config that
   lists several components into one folder each, and update the paths in
   the workflow.
3. **Workflow name.** The workflow is `.github/workflows/release.yaml`.
   Rename `release-please.yaml` with `git mv`.
4. **Release PR title.** Each config sets `component`,
   `"pull-request-title-pattern": "chore(${component}): v${version}"`, and
   `"component-no-space": true`.
5. **Manifest.** A package that was never released is left out of the
   manifest, with `initial-version` in its config. A `0.0.0` counts as a
   release, so `initial-version` is ignored and a first release with only
   `fix:` commits is `0.0.1`.
6. **Repository settings.** PR creation is allowed
   (`gh api repos/<owner>/<repo>/actions/permissions/workflow` returns
   `can_approve_pull_request_reviews: true`), and only squash merging is on,
   with the PR title as its message.
7. **Token.** `RELEASE_PLEASE_TOKEN` is set (`gh secret list`) when the
   Release PR needs its checks or a tag starts another workflow.
8. **Version files.** Every extra file has its `x-release-please-version`
   marker, and a `.yaml` extra file has `"type": "generic"`.

## Troubleshooting

### No Release PR is created

1. **Check commit types.** Only `feat:`, `fix:`, and `deps:` commits are
   releasable. A branch with only `chore:` commits will not trigger a PR.
   Read the squashed subjects on `main` (`git log --oneline`): a subject
   without a type is ignored. Check PR titles to prevent it (step 6).
2. **Check for a stale `autorelease: pending` label.** If a previous Release
   PR was merged but the label was not removed, release-please thinks a
   release is still in progress. Remove the label manually and re-run the
   workflow.
3. **Re-run the workflow.** Go to Actions → release → re-run the
   last failed or skipped run.

### Workflow fails with permission error

- Ensure the workflow has `contents: write`, `issues: write`, and
  `pull-requests: write` permissions.
- Ensure "Allow GitHub Actions to create and approve pull requests" is
  enabled in repository settings.

### Checks or the publish workflow never start

The Release PR and the tag were created with `GITHUB_TOKEN`, which starts no
other workflow. Set the `RELEASE_PLEASE_TOKEN` secret to a PAT.

### A package got a release it shouldn't have

Check the files the commit changed, not its scope. A commit that changes
files in two packages releases both, and the root package (`.`) releases on
every commit unless the other packages are in its `exclude-paths`.

### Version is wrong in the manifest

Edit `.github/release_please/<component>/manifest.json` directly to set the
correct version, then commit. Release Please reads this file as the source of truth.

### Release PR was merged but no tag was created

This can happen if the workflow did not run after the merge. Manually
re-run the `release` workflow on `main`. It will detect the merged
Release PR and create the tag.

---

## Guardrails

- Merge the Release PR **only** when the team is ready to ship. It is safe
  to leave it open and let it accumulate more changes.
- Never manually edit `CHANGELOG.md` entries that release-please manages —
  your changes will be overwritten on the next run.
- Never cancel a `release` run in progress (`cancel-in-progress: false`):
  a run cancelled between the tag and the publish leaves a tag with no
  release.
- Keep `release-please-action` pinned to a major version tag (e.g., `@v5`)
  and let Dependabot handle updates.
- Use squash-merge for all PRs to maintain a clean, linear history that
  release-please can parse reliably.
