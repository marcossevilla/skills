---
name: dart-package-scout
description: >-
  Checks a Dart or Flutter plan or change for code the SDK or a vetted
  package already provides, and reports "for X, use package:Y" with a
  snippet, pros and cons, and an include or skip recommendation, adding
  nothing until the user says yes. Covers dart:collection, dart:async,
  collection, async, stream_transform, quiver, dart-neats (retry,
  sanitize_html), the dart.dev, tools.dart.dev, and google.dev packages,
  and Flutter Favorites, defaulting to the Very Good Ventures pick where
  packages compete without pushing a project off one it uses. Also adds a
  one-line rule to AGENTS.md or CLAUDE.md. Use it between planning and
  building a Dart or Flutter feature, before writing a helper, cache, retry
  loop, debounce, parser, or data structure, when reviewing a Dart diff for
  hand-rolled code, and whenever the user asks if a package exists for
  something, which package to use, or how to avoid reinventing the wheel.
license: MIT
compatibility: >-
  Dart or Flutter project with a pubspec.yaml. Uses the Dart MCP server's
  `pub` and `pub_dev_search` tools when available, and `dart pub` or
  `flutter pub` otherwise. Needs rg.
---

# Dart package scout

Agents write a `groupBy` loop, a retry with backoff, or a debounce timer from scratch because nothing stops them. The Dart team, Google, and the Flutter community already maintain tested versions of most of these. This skill finds those matches in a plan or a change and tells the user, with enough detail to decide without opening pub.dev.

The skill only advises. It changes no code and adds no dependency until the user says yes.

It has two jobs, run in order:

1. **Setup**: make sure the project's memory file has a one-line rule, so agents check for packages even when this skill isn't loaded.
2. **Check**: review the plan or the change, and report each part a package covers.

## 1. Setup

Look for the rule in the project's memory files: `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md`, and the files under `.cursor/rules/`. Search for the skill's name first, then read the files for a rule that says the same thing in other words.

```sh
rg -il 'dart-package-scout|vetted package|reinvent' AGENTS.md CLAUDE.md GEMINI.md .github/copilot-instructions.md .cursor/rules 2>/dev/null
```

- **The rule is there**: skip to the check. Also look at the change for signs the rule was ignored: a helper the catalog covers, written by hand after the rule was added, goes into the report as a finding like any other.
- **The rule is missing**: propose adding it, and wait for a yes. Pick the file agents already read: `AGENTS.md` when it exists, `CLAUDE.md` when it's the only one, and only one of them when `CLAUDE.md` imports `AGENTS.md` (`@AGENTS.md`). With no memory file at all, offer to create `AGENTS.md`. Put the rule under an existing section about dependencies or code style when there is one.

The rule, as one line:

```markdown
- Before writing a helper, check whether the Dart SDK, a package already in `pubspec.yaml`, or a vetted package (dart.dev, tools.dart.dev, google.dev, Flutter Favorites) already does it. Propose it with a snippet, its pros and cons, and a recommendation, and ask before adding it. The `dart-package-scout` skill has the catalog.
```

Ask about the rule in the same message as the check's report, so the user answers once.

## 2. Check

### Learn the project

Read `pubspec.yaml`, and `pubspec.lock` when it exists. Note:

- whether it's a Flutter app, a Flutter package, or a pure Dart package. A pure Dart package can't use a package that depends on Flutter.
- whether it's published (no `publish_to: none`). Every dependency of a published package becomes a dependency of its users, which raises the bar for adding one.
- the SDK constraint. A package version that needs a newer SDK is a con.
- the direct dependencies, and the packages already in `pubspec.lock`.
- packages that compete with a catalog pick, such as `riverpod`, `provider`, `get_it`, `mockito`, `auto_route`, or `freezed`. See "Competing packages" in [references/flutter.md](references/flutter.md).

In a workspace or monorepo, read the `pubspec.yaml` of the package the change touches.

### Find what a package covers

The input is whatever the user is about to build or has built:

- **A plan**: the plan in the conversation or the plan file the user points to. List each step that will write logic of its own.
- **A change**: `git diff` against the base branch, or the files the user names. Read the added code.

Match each item against the catalog, in this order:

1. [references/dart.md](references/dart.md): the Dart SDK, the dart.dev, tools.dart.dev, and google.dev packages, dart-neats, and quiver. Its "Signs in code" table lists hand-written patterns and what replaces them.
2. [references/flutter.md](references/flutter.md): Flutter SDK features, the Very Good Ventures picks, Flutter Favorites, and the competing packages table. Read it only for Flutter projects.

Read the section that matches the need, not the whole file.

When the catalog has nothing for a need that looks generic (a date parser, a color library, a QR code), search pub.dev with the Dart MCP server's `pub_dev_search` tool, or `https://pub.dev/api/search?q=<query>`. Offer a result only when it meets all of these, and mark it **unvetted** in the report:

- a verified publisher
- at least 140 of 160 pub points (`https://pub.dev/api/packages/<name>/score`)
- a release in the last 12 months, and not discontinued
- support for the project's platforms and SDK constraint

Skip a finding when the code is the project's own domain logic. The skill is for generic problems, not for replacing business rules with a package that almost fits.

### Decide

For each finding, prefer, in order:

1. **The Dart or Flutter SDK.** No dependency at all.
2. **A package the project already depends on directly.** It costs nothing new.
3. **A package already in `pubspec.lock`.** It's already downloaded and built. It still has to be added as a direct dependency before the code imports it, or the `depend_on_referenced_packages` lint fails.
4. **A new catalog package**, preferring dart.dev, tools.dart.dev, and google.dev over Flutter Favorites, and Flutter Favorites over other publishers.
5. **An unvetted pub.dev result.**

Recommend **include** when the package replaces code that is easy to get wrong (concurrency, retries, time, caching, cryptography, HTML sanitizing, parsing, paths across platforms), or code that would appear in several places. Recommend **skip** when it saves two or three lines used once, when a published package would pass a heavy dependency to its users for a small gain, or when it competes with a package the project already uses.

When the project already uses a package that competes with a catalog pick, recommend within what the project uses, and name the conflict. Don't propose switching: two state management or routing packages in one app is worse than either one alone.

## Report

Stop before changing anything. Give the report in your reply, in this shape:

````markdown
## Package check: <plan or change name>

### 1. <the need, in the plan's words>

**Use:** `package:retry`: `retry()` with exponential backoff (google.dev, new dependency)

```dart
// Instead of a hand-written loop with Future.delayed:
final response = await retry(
  () => client.get(uri).timeout(const Duration(seconds: 5)),
  retryIf: (e) => e is SocketException || e is TimeoutException,
  maxAttempts: 3,
);
```

**Pros:** Backoff with jitter, tested, about 200 lines with no dependencies of its own.
**Cons:** One new dependency for one call site.
**Recommendation:** Include. Retry loops tend to have bugs, such as retrying non-transient errors or missing jitter.

### 2. ...

### Summary

| # | Need             | Package      | Status    | Recommendation |
| - | ---------------- | ------------ | --------- | -------------- |
| 1 | Retry on failure | `retry`      | new       | Include        |
| 2 | Group by status  | `collection` | in lock   | Include        |
| 3 | Pad a string     | `dart:core`  | SDK       | Include        |
| 4 | Debounce search  | `rxdart`     | conflicts | Skip           |
````

Write the snippet in the project's own code: its names, its types, the call site from the plan or the diff. A generic example from the package's README doesn't show how the package fits. Keep each snippet under 15 lines.

End with one question, using the agent's question tool when it has one: which findings to apply, and, when setup found the rule missing, whether to add it and to which file. Something the user didn't answer counts as a no.

## Apply

Only for the findings the user approved:

1. Add new dependencies with the Dart MCP server's `pub` tool, `command: add`. Pass every package in one call through `packageNames`, with `dev:` in front of the ones only tests use (`dev:mocktail`, `dev:fake_async`). Without the MCP server, run `dart pub add` or `flutter pub add`, through `fvm` when the project has a `.fvmrc`. Let pub pick the version.
2. Add the rule line to the memory file the user picked.
3. Build the feature, or change the code, with the approved packages. Findings the user skipped stay hand-written, and get no second proposal.
4. Run the analyzer and the tests of the changed package.

Report the packages added, with the versions pub picked, and the files that changed.
