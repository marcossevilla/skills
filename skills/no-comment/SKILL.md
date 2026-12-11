---
name: no-comment
description: >-
  Deletes the comments of a repository, or of one path in it, in any language.
  Reads every comment with its code and sorts it as a tautology, stale, an
  excuse, a guard, or a decision record, then stops for review: tautologies and
  stale comments are deleted, an excuse becomes an issue, a guard stays next to
  its code, and a decision record moves into an ADR or the docs before it is
  deleted. A comment also stays when a lint the repository enables requires
  it, such as public_member_api_docs or document_ignores. Use it whenever asked
  to delete, clean up, audit, or explain the comments of a file, folder, or
  repository, or to make code speak for itself, even if the word "comment" is
  not used.
license: MIT
compatibility: Needs rg. Filing issues needs gh and a GitHub remote.
---

# No comment

A comment is a second copy of what the code says, and the copy goes out of date while the code keeps working. This skill deletes comments without losing what they knew: a script can find them, but only reading each one with its code tells what it is worth.

The scope is the path the user gave, a file or a folder, and the whole repository otherwise. Work from the repository root. When asked only to audit or explain the comments, do steps 1 to 3 and stop at the report of step 3.

## 1. Learn the rules of the repository

Read `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, and the README before touching anything. They can say that comments are wanted somewhere, and they name the formatter, analyzer, and test commands used in step 5. Run the analyzer once now and save its warnings, so the ones already there are not blamed on the cleanup.

Then find every lint that requires a comment, because deleting a comment it asks for breaks the analyzer. Most require doc comments. A doc comment documents a declaration for its readers (`///` and `/** */` in Dart, Swift, Kotlin, and Rust, JSDoc in JavaScript and TypeScript, a Python docstring, a Go comment on an exported name).

| Language              | Lint that requires a comment                     | Where it is turned on                                         |
| --------------------- | ------------------------------------------------ | ------------------------------------------------------------- |
| Dart                  | `public_member_api_docs` (doc comments)          | `analysis_options.yaml` and every file its `include:` reaches |
| Dart                  | `document_ignores` (a reason above `// ignore:`) | `analysis_options.yaml` and every file its `include:` reaches |
| JavaScript/TypeScript | `jsdoc/require-jsdoc` (doc comments)             | the ESLint config                                             |
| JavaScript/TypeScript | `eslint-comments/require-description` (a reason) | the ESLint config                                             |
| Python                | Ruff or pydocstyle `D1` rules (`D100` to `D107`) | `pyproject.toml`, `ruff.toml`, `setup.cfg`                    |
| Rust                  | `missing_docs`                                   | `#![deny(missing_docs)]`/`warn`, `Cargo.toml` `[lints]`       |
| Go                    | revive `exported`                                | `.golangci.yml`, `revive.toml`                                |
| Swift                 | SwiftLint `missing_docs`                         | `.swiftlint.yml`                                              |
| Kotlin                | detekt `UndocumentedPublic*`                     | `detekt.yml`                                                  |

Follow includes: a Dart file that includes `package:very_good_analysis` gets its lints from that package unless `analysis_options.yaml` turns them off. When unsure, delete one such comment, run the analyzer, and put the comment back: a new warning settles it. When no doc lint is on, doc comments are comments like any other.

Only the doc comments the lint requires are protected. One on a private member, or a `///` inside a function body, is still in scope, and decision records hide in them, so sort them in step 3 like any other comment. Keep the library doc of a package's entry point (`lib/<package>.dart` in Dart, `//!` in a Rust `lib.rs`), because the package site shows it.

Finally, look for a comment check the repository already has: a script with a `baseline.json` built from [references/ci-check.md](references/ci-check.md), usually under `tool/no_comment/` or `scripts/no_comment/`, and named in `AGENTS.md`. When there is one, it is the list to work from in step 2 and the gate in step 5.

## 2. Find the comments

With a comment check, run it with `--list [path]`: it prints how many comment lines each file has, already without strings, directives, and generated files. Otherwise search with `rg`, which skips ignored files, and adjust the patterns to the languages in scope:

```sh
rg -n --no-heading -e '^\s*(//|#|/\*|\*|--|<!--)' [path]
rg -n --no-heading -e '\S\s+(//|#)\s' [path]
```

The first finds comment lines, the second comments at the end of a line of code. Both match strings and URLs too, so confirm each hit by reading it. Read every comment with the code around it: a comment cannot be sorted without the code it talks about. A block of consecutive comment lines is one comment.

Leave these alone, and do not count them:

- Directives a tool reads: `// ignore:`, `# noqa`, `# type: ignore`, `eslint-disable`, `// @ts-expect-error`, `# shellcheck disable=`, `// swiftlint:disable`, `#[allow(...)]`, `//go:build`, `# frozen_string_literal`, `// coverage:ignore-`, `// dart format off`, release-please markers (`x-release-please-version`, `x-release-please-start-version` … `x-release-please-end`, and the `major`, `minor`, and `patch` forms), encoding lines, and shebangs. A release-please marker usually trails a line of code, such as `version: 0.1.0 # x-release-please-version`; deleting it stops release-please from bumping that line. A script that skips them must match each one exactly, colon included: `// ignore` without the colon also matches prose such as `// ignore the cache`.
- License headers the repository puts on every file.
- Generated files: names such as `*.g.dart`, `*.freezed.dart`, `*.pb.go`, `*_pb2.py`, or a header such as `GENERATED CODE - DO NOT MODIFY`.
- Text that is the content, not a note about it: Markdown, config templates whose comments document options for users, and fixtures a test reads. A comment check excludes each template by its path.

## 3. Sort each one

Give every comment exactly one category:

| Category        | It is one when                                                                                                                                                                            | What to do                        |
| --------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------- |
| Tautology       | It repeats what the code under it already says: a name, a type, a step.                                                                                                                   | Delete it.                        |
| Stale           | It talks about code, behavior, or a name that is no longer there. Check it against the current code, not only `git log -L`, instead of trusting it.                                       | Delete it.                        |
| Excuse          | It explains why a shortcut is fine: a skipped test, an ignored lint, a swallowed error, a known bug, a `TODO`, a "for now".                                                               | Delete it and draft an issue.     |
| Guard           | It explains why the code next to it must stay as it is, and a reader of the code alone would likely change it by mistake: a sticky flag, an order that matters, a catch that stays broad. | Keep it, shortened to the reason. |
| Decision record | It explains a choice that spans files or modules, or the history behind it.                                                                                                               | Record it, then delete it.        |

When torn between a tautology and a guard, ask whether a reader of the code alone would undo the choice by accident. If so, keep it as a guard. When torn between a guard and a decision record, ask whether the reason is about this code or about a choice beyond it.

In tests, put a comment's point into the test name where you can. A comment that explains why the setup is built a certain way (a timing, a runner type, a fixture's shape) is a guard.

A comment above a directive such as `// ignore:` is an excuse, unless the repository keeps a list of accepted suppressions that includes that directive. When a lint requires it (step 1), keep it and still draft the issue.

Then stop before changing anything. Give the report in your reply and write no file for it, not even a plan:

- The count per category, and a list per category with file, line, and the comment's first words.
- Every guard and decision record called out, with where each record would go.
- Each excuse issue as a draft: title, the files, and the body described in step 4.
- When the scope holds several packages or top-level folders, a proposal to land one commit or pull request per package or folder.

End the report with a question, using the agent's question tool when it has one, and wait for the answer before step 4. Ask:

- Which items to delete, and which to keep or move to another category.
- Whether to file the excuse issues on GitHub, or only list them.
- Whether to write the decision records where the report proposes.
- Whether to open a pull request, and whether to split it per package or folder.

Each of these happens only on a yes. Something the user did not answer counts as a no, so ask again rather than guess.

## 4. Act

Do only what the user said yes to in step 3.

- **Delete** the comment lines. With many doc comments to delete, delete them together, run the analyzer, and restore the ones it flags. Remove the blank line a deleted comment leaves between two members, and anything that only held the comment, such as an empty block or a bare `library;`. Deleting the only comment in a block can trip an empty-block lint: in Dart, `empty_catches` accepts the block once the parameter is renamed to `catch (_)`.
- **Rename instead** when a comment only describes what the code does, such as a unit, a number, or a rule. Put it in the name of the variable, function, or test, then delete the comment.
- **Guard**: cut it to the reason the code must stay as it is. Drop the history and the restated code.
- **Excuse**: on a GitHub remote, look for an open issue about the same shortcut first (`gh issue list --state open --search "<words>"`). Put the copies of one excuse in one issue. The issue quotes the comment, names the files, says why the shortcut is a problem, and what done looks like. File them only if the user said yes to filing in step 3; otherwise, or without a GitHub remote, list each excuse in the report. Do not fix the shortcut here; that is its own change.
- **Decision record**: if the user said no to writing it, keep the comment and list it in the report. Otherwise put it in the first of these places that fits:
  1. An ADR folder (`doc/adr/`, `docs/adr/`, `docs/decisions/`, `adr/`). Add a bullet with the choice and its reason to the ADR about the same subject, or write a new one with the next number in the format of the others.
  2. `AGENTS.md` or the README of the package, when the comment says how the code works rather than why a choice was made, or what they already say covers it.
  3. A new `adr/0001-<subject>.md` in the docs folder the repository already has (`doc/` or `docs/`), or in `docs/` when there is none. Keep it short: context, decision, consequences.

  Keep the words of the comment where they are accurate, and correct them where the code says otherwise.

## 5. Verify

Regenerate files that embed edited source, such as Mason bundles, before the checks. Then run the commands the repository uses, as found in step 1: the formatter on the changed files, the analyzer, and the tests of every package whose code changed. Compare the analyzer's warnings with the ones saved in step 1. Then rerun the searches of step 2 on the scope: only guards, comments a lint requires, and the exceptions should remain.

With a comment check, run it with `--update [path]` to lower the baseline, then run it with no arguments: it must pass. `--update` never raises a number, so a failure there means a comment was added and has to go.

Deleting a comment must not change behavior or a test result. If the analyzer reports a missing comment, step 1 got the lint wrong: restore the comments it asks for.

## 6. Report

Say how many comments went into each category, link the issues filed and the ADRs or docs that changed, list any excuses left unfiled, and say how many comments are left in scope and why each kind stayed.

Commit as `refactor: delete the comments of <scope>`, so the change does not release anything. When the user approved splitting the scope, make one commit per package or folder. Open a pull request, one per package or folder when split, only if the user said yes to it in step 3; otherwise leave the commits on the branch and say so.

## 7. Enforce it in CI (optional)

Without a check, comments come back. When the repository has no comment check yet, ask the user whether to add one; skip this step on a no, and never add it unasked.

On a yes, read [references/ci-check.md](references/ci-check.md) and follow it exactly: it specifies the script, the baseline, the tests, the CI job, the ADR, and the rollout. It is the same check for every repository, written in the language each one already uses, so do not change its behavior to fit one repository; only fill in what it leaves to the repository (paths, languages, exclusions, directives, CI style). It lands as its own commit, `ci: fail on new comments`, after the cleanup commit.
