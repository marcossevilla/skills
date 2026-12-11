# Release Please — Reference Templates

Copy-paste templates for all files needed to set up release-please.

---

## GitHub Actions workflow

### `.github/workflows/release.yaml` (general)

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
          config-file: .release-please-config.json
          manifest-file: .release-please-manifest.json
```

### `.github/workflows/release.yaml` (with path filter — Dart/Flutter)

Useful when the repository also has a docs site or other sub-directories
that should not trigger a release PR on every push:

```yaml
name: release

concurrency:
  group: release
  cancel-in-progress: false

on:
  push:
    branches:
      - main
    paths:
      - "**"
      - "!.github/workflows/site.yaml"
      - "!site/**"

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
          config-file: .release-please-config.json
          manifest-file: .release-please-manifest.json
```

---

## Config file

### `.release-please-config.json` (general — single package)

```json
{
  "$schema": "https://raw.githubusercontent.com/googleapis/release-please/main/schemas/config.json",
  "changelog-sections": [
    { "type": "feat", "section": "Features" },
    { "type": "fix", "section": "Bug Fixes" },
    { "type": "refactor", "section": "Refactors" },
    { "type": "chore", "section": "Miscellaneous Chores" },
    { "type": "docs", "section": "Docs" }
  ],
  "pull-request-header": ":rotating_light: There are changes ready for release :rocket:\n\nℹ Merge this PR once the team confirms the release is ready.\n",
  "pull-request-title-pattern": "chore: ${version}",
  "packages": {
    ".": {
      "release-type": "simple",
      "changelog-path": "CHANGELOG.md"
    }
  }
}
```

### `.release-please-config.json` (Dart/Flutter — single package)

```json
{
  "$schema": "https://raw.githubusercontent.com/googleapis/release-please/main/schemas/config.json",
  "changelog-sections": [
    { "type": "feat", "section": "Features" },
    { "type": "fix", "section": "Bug Fixes" },
    { "type": "refactor", "section": "Refactors" },
    { "type": "chore", "section": "Miscellaneous Chores" },
    { "type": "docs", "section": "Docs" }
  ],
  "pull-request-header": ":rotating_light: There are changes ready for release :rocket:\n\nℹ Merge this PR once the team confirms the release is ready.\n",
  "pull-request-title-pattern": "chore: ${version}",
  "include-component-in-tag": false,
  "packages": {
    ".": {
      "release-type": "dart",
      "changelog-path": "CHANGELOG.md",
      "extra-files": ["lib/src/version.dart"]
    }
  },
  "exclude-paths": [
    ".github",
    ".release-please-manifest.json",
    ".release-please-config.json",
    "CONTRIBUTING.md"
  ]
}
```

> Remove `"extra-files"` if your package does not expose a version constant.
> Each extra file needs a `x-release-please-version` marker (see below).

### `.release-please-config.json` (Flutter app in a workspace)

```json
{
  "$schema": "https://raw.githubusercontent.com/googleapis/release-please/main/schemas/config.json",
  "packages": {
    ".": {
      "release-type": "simple",
      "changelog-path": "CHANGELOG.md",
      "initial-version": "0.1.0",
      "extra-files": [
        { "type": "generic", "path": "packages/app/pubspec.yaml" }
      ]
    }
  }
}
```

With the marker on the version line of the app:

```yaml
version: 0.1.0 # x-release-please-version
```

> The marker replaces the whole version, so keep `+build` out of it and pass
> `--build-number` when building.

### `.release-please-config.json` (Dart/Flutter — monorepo with docs site)

Modelled after [Very Good CLI](https://github.com/VeryGoodOpenSource/very_good_cli):

```json
{
  "$schema": "https://raw.githubusercontent.com/googleapis/release-please/main/schemas/config.json",
  "changelog-sections": [
    { "type": "feat", "section": "Features" },
    { "type": "fix", "section": "Bug Fixes" },
    { "type": "refactor", "section": "Refactors" },
    { "type": "chore", "section": "Miscellaneous Chores" },
    { "type": "docs", "section": "Docs" }
  ],
  "pull-request-header": ":rotating_light: There are changes ready for release :rocket:\n\nℹ Merge this PR once the team confirms the release is ready.\n",
  "pull-request-title-pattern": "chore: ${version}",
  "include-component-in-tag": false,
  "separate-pull-requests": true,
  "packages": {
    ".": {
      "release-type": "dart",
      "changelog-path": "CHANGELOG.md",
      "extra-files": ["lib/src/version.dart"],
      "exclude-paths": ["site", ".release-please-manifest.json"]
    },
    "site": {
      "release-type": "node",
      "changelog-path": "CHANGELOG.md",
      "component": "site",
      "include-component-in-tag": true,
      "pull-request-title-pattern": "chore(site): ${version}"
    }
  },
  "exclude-paths": [
    ".github",
    ".release-please-manifest.json",
    ".release-please-config.json",
    "CONTRIBUTING.md"
  ]
}
```

### One config per package (`.github/release-please/<package>/`)

An app at the root and an API in `packages/api`, each with its own Release
PR, tag (`app-v0.2.0`, `api-v0.3.0`), and changelog.

`.github/release-please/app/config.json`:

```json
{
  "$schema": "https://raw.githubusercontent.com/googleapis/release-please/main/schemas/config.json",
  "bootstrap-sha": "<full commit sha>",
  "label": "autorelease: pending,release: app",
  "packages": {
    ".": {
      "release-type": "simple",
      "component": "app",
      "pull-request-title-pattern": "chore(${component}): ${version}",
      "component-no-space": true,
      "initial-version": "0.1.0",
      "exclude-paths": ["packages/api"],
      "extra-files": [
        { "type": "generic", "path": "packages/app/pubspec.yaml" }
      ]
    }
  }
}
```

`.github/release-please/api/config.json`:

```json
{
  "$schema": "https://raw.githubusercontent.com/googleapis/release-please/main/schemas/config.json",
  "bootstrap-sha": "<full commit sha>",
  "label": "autorelease: pending,release: api",
  "packages": {
    "packages/api": {
      "release-type": "dart",
      "component": "api",
      "pull-request-title-pattern": "chore(${component}): ${version}",
      "component-no-space": true,
      "initial-version": "0.1.0"
    }
  }
}
```

Each `manifest.json` starts as `{}` and only lists its own package.

`.github/workflows/release.yaml`, one step per config in the same job:

```yaml
jobs:
  release:
    runs-on: ubuntu-latest
    steps:
      - name: 🏷️ Release Please (app)
        uses: googleapis/release-please-action@v5
        with:
          token: ${{ secrets.RELEASE_PLEASE_TOKEN || secrets.GITHUB_TOKEN }}
          config-file: .github/release-please/app/config.json
          manifest-file: .github/release-please/app/manifest.json

      - name: 🏷️ Release Please (api)
        uses: googleapis/release-please-action@v5
        with:
          token: ${{ secrets.RELEASE_PLEASE_TOKEN || secrets.GITHUB_TOKEN }}
          config-file: .github/release-please/api/config.json
          manifest-file: .github/release-please/api/manifest.json
```

---

## Manifest file

### `.release-please-manifest.json` (single package, already released)

```json
{
  ".": "0.1.0"
}
```

### `.release-please-manifest.json` (monorepo with site)

```json
{
  ".": "0.1.0",
  "site": "0.1.0"
}
```

> Each entry is the last released version. For a package that was never
> released, start with `{}` and set `"initial-version"` in the config.
> Release Please updates this file automatically after each release. Do not
> edit it manually unless you need to correct a version that got out of sync.

### `bootstrap-sha` (first run on an existing repository)

Add it at the top level of the config so the first Release PR only lists
commits after it. Use the full SHA of the commit before the first one to
include. Delete it once the first Release PR is merged.

```json
{
  "$schema": "https://raw.githubusercontent.com/googleapis/release-please/main/schemas/config.json",
  "bootstrap-sha": "<full commit sha>",
  "packages": {
    ".": {
      "release-type": "dart",
      "initial-version": "0.1.0"
    }
  }
}
```

---

## pub.dev publish workflow (Dart/Flutter)

### `.github/workflows/pub_publish.yaml`

Triggered automatically when release-please creates a version tag:

```yaml
name: pub_publish

on:
  push:
    tags:
      - "v[0-9]+.[0-9]+.[0-9]+*"
  workflow_dispatch:

jobs:
  publish:
    permissions:
      id-token: write # Required for OIDC authentication with pub.dev
    runs-on: ubuntu-latest
    steps:
      - name: 📚 Git Checkout
        uses: actions/checkout@v4

      - name: 🎯 Setup Dart
        uses: dart-lang/setup-dart@v1
        with:
          sdk: stable

      - name: 📦 Install Dependencies
        run: dart pub get

      - name: 📢 Publish
        run: dart pub publish --force
```

> To pin a specific Dart SDK version (recommended for reproducibility),
> replace `sdk: stable` with the version string, for example `sdk: "3.5.0"`.

---

## PR title check

### `.github/workflows/semantic_pull_request.yaml`

Runs only when the title can change, not on every push to the PR:

```yaml
name: semantic_pull_request

on:
  pull_request:
    types:
      - opened
      - edited
      - reopened
    branches:
      - main

permissions:
  pull-requests: read

jobs:
  semantic_pull_request:
    uses: VeryGoodOpenSource/very_good_workflows/.github/workflows/semantic_pull_request.yml@v2
```

> Outside a Very Good project, use `amannn/action-semantic-pull-request`
> instead. Make the check required in the branch rules.

---

## PAT (Personal Access Token)

The workflow falls back to `GITHUB_TOKEN`, which opens the Release PR and
creates the tag. GitHub starts no workflow from what that token creates, so:

- the checks don't run on the Release PR
- a workflow triggered by the release tag (like `pub_publish.yaml`) never
  starts

To get either one, set the `RELEASE_PLEASE_TOKEN` secret to a fine-grained
PAT scoped to the repository, with these permissions:

| Permission    | Access       | Why                              |
| ------------- | ------------ | -------------------------------- |
| Contents      | Read & write | Push the release branch, tags    |
| Pull requests | Read & write | Open and update Release PRs      |
| Issues        | Read & write | Manage the `autorelease:` labels |

A classic PAT needs the `repo` scope.

---

## version.dart pattern (Dart/Flutter CLI tools)

If your package exposes a version constant, create `lib/src/version.dart`:

```dart
/// The current version of the package.
const packageVersion = '0.1.0'; // x-release-please-version
```

Add it to `extra-files` in `.release-please-config.json`. release-please
updates the version on the marked line on every release, and leaves any line
without the marker untouched.

---

## Release PR lifecycle labels

| Label                    | Meaning                                                     |
| ------------------------ | ----------------------------------------------------------- |
| `autorelease: pending`   | Release PR is open and waiting to be merged                 |
| `autorelease: tagged`    | Release PR was merged; tag was created                      |
| `autorelease: published` | GitHub Release was published (set by your publish workflow) |

If a `autorelease: pending` label is stuck on a closed PR, remove it
manually and re-run the `release` workflow to unblock future releases.

---

## Useful links

- [release-please repository](https://github.com/googleapis/release-please)
- [release-please-action](https://github.com/googleapis/release-please-action)
- [Conventional Commits spec](https://www.conventionalcommits.org/en/v1.0.0/)
- [Semantic Versioning](https://semver.org/)
- [Publishing Dart packages](https://dart.dev/tools/pub/publishing)
- [pub.dev automated publishing](https://dart.dev/tools/pub/automated-publishing)
- [release-please manifest config docs](https://github.com/googleapis/release-please/blob/main/docs/manifest-releaser.md)
- [release-please customizing docs](https://github.com/googleapis/release-please/blob/main/docs/customizing.md)
