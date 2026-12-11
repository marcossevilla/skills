# Comment check: specification

This is the source of truth for the check that keeps a repository free of new comments. Build it in the language of the repository, but make it behave exactly as written here, so every repository that runs `no-comment` gets the same check. When a rule here does not settle a case, pick the reading that counts the text as a comment (see section 5) and add a test for it.

## Contents

1. What gets added
2. Where it lives
3. Which files are scanned
4. What counts as a comment
5. The scanner
6. The baseline
7. The command
8. Tests
9. CI job
10. Decision records and agent instructions
11. Rollout

## 1. What gets added

| Piece           | Purpose                                                                             |
| --------------- | ----------------------------------------------------------------------------------- |
| Script          | Counts the comment lines of every tracked file and compares them with the baseline. |
| `baseline.json` | How many comment lines each file is still allowed. Only goes down.                  |
| Tests           | Prove the scanner tells comments from strings, directives, and generated code.      |
| CI job          | Runs the tests and the check on every pull request that touches a scanned file.     |
| ADR             | Records the rule and its reasons: "No comments in the code".                        |
| `AGENTS.md`     | One paragraph so every agent knows the rule and the command.                        |

The script finds comments; it never judges them. Deleting the ones that are left is the job of the skill, because telling a tautology from a guard or a decision takes reading the comment with its code. The guards the skill keeps stay in the baseline.

## 2. Where it lives

Put the pieces in one folder the repository owns:

- The folder where the repository keeps its scripts, if it has one (`tool/`, `scripts/`, `bin/`), plus `no_comment/`. Otherwise `tool/no_comment/`.
- In it: the script (`comments.<ext>`), `baseline.json`, and the tests (in the layout the test runner of that language expects).

Write the script in the language the repository already builds and tests in CI, so the job needs no new toolchain: Dart for a Dart or Flutter repository, TypeScript or JavaScript for a Node one, Python for a Python one, Go for a Go one. A repository with several languages uses the one its CI already sets up for most jobs. Use only the standard library and packages the repository already depends on; if a package is needed (such as `package:test`), it goes where dev dependencies of that language go.

Hard-code these paths as constants at the top of the script: the baseline, the script itself, and the ADR. The messages print them.

## 3. Which files are scanned

1. List the tracked files with `git ls-files -z`. If it fails, print `Run it from the root of the repository.` to stderr and exit with 2.
2. Skip files that do not exist on disk (deleted but not staged).
3. Skip excluded files (see below).
4. Map the file to a language by its name. Files with no language are skipped.

Map only the languages the repository has, from this table. Add a row for a language that is missing, with the same level of detail.

| Language              | Files                                                                | Comment syntax                                |
| --------------------- | -------------------------------------------------------------------- | --------------------------------------------- |
| Dart                  | `*.dart`                                                             | `//`, `///`, `/* */` (nests)                  |
| TypeScript/JavaScript | `*.ts`, `*.tsx`, `*.js`, `*.jsx`, `*.mjs`, `*.cjs`                   | `//`, `/* */` (does not nest)                 |
| Go                    | `*.go`                                                               | `//`, `/* */` (does not nest)                 |
| Rust                  | `*.rs`                                                               | `//`, `///`, `//!`, `/* */` (nests)           |
| Swift                 | `*.swift`                                                            | `//`, `///`, `/* */` (nests)                  |
| Kotlin                | `*.kt`, `*.kts`                                                      | `//`, `/* */` (nests)                         |
| Java, C, C++, C#      | `*.java`, `*.c`, `*.h`, `*.cc`, `*.cpp`, `*.hpp`, `*.cs`, `*.m`      | `//`, `/* */` (does not nest)                 |
| Python                | `*.py`                                                               | `#`; docstrings count as doc comments (see 4) |
| Shell                 | `*.sh`, `*.bash`, `*.zsh`, `Dockerfile`, `Containerfile`, `Makefile` | `#` at the start of a word                    |
| YAML                  | `*.yaml`, `*.yml`                                                    | `#` at the start of a word, outside scalars   |
| TOML                  | `*.toml`                                                             | `#` outside strings                           |

Markdown, plain text, JSON, lock files, and fixtures are never scanned: their text is content, not a note about code.

Exclude, as a list of regular expressions over the path from the root:

- Generated code: the suffixes the repository's generators write (`\.g\.dart$`, `\.freezed\.dart$`, `\.gen\.dart$`, `\.mocks\.dart$`, `\.pb\.go$`, `_pb2\.py$`, `\.generated\.`), and the folders they write into (`/gen/`, `/generated/`, l10n output).
- Folders a framework creates and the repository does not edit by hand: for Flutter, `android/`, `ios/`, `macos/`, `linux/`, `windows/`, `web/` of each app; vendored code (`vendor/`, `third_party/`).
- Config templates whose comments document options for users, such as a sample config a user copies. List each one by its full path, never by a pattern, so a new file is never excluded unseen.
- Any file whose first five lines contain `GENERATED CODE`, `DO NOT EDIT`, `Code generated .* DO NOT EDIT`, or `@generated`. Check this after the name rules so most files are never opened twice.

Find the real list by looking at the repository: read the generator configs (`build.yaml`, `l10n.yaml`, `buf.gen.yaml`, `sqlc.yaml`) and the `.gitattributes` `linguist-generated` entries. Every exclusion needs a test.

## 4. What counts as a comment

A comment is the text from its opening token to the end of the line (line comment) or to its closing token (block comment). It counts as one line per source line it spans. The script reports line numbers, starting at 1.

Not comments, and never counted:

- **Directives a tool reads**, when the whole comment is the directive. A directive is matched by an anchored regular expression per language, so `// ignore: a, b` is not counted but `// ignore: a because it is slow` is: the text after a directive is a reason, and a reason is a comment. Start from this list and keep only what the repository's tools read:

  | Language | Directives                                                                                                                                                                                                                                                                                                                     |
  | -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
  | Dart     | `// ignore: <codes>`, `// ignore_for_file: <codes>`, `// coverage:ignore-(start\|end\|line\|file)`, `// dart format (off\|on\|width=N)`, `// @dart=X.Y`                                                                                                                                                                        |
  | TS/JS    | `// @ts-(ignore\|expect-error\|nocheck\|check)`, `// eslint-disable…`, `/* eslint-disable … */`, `/// <reference … />`, `// prettier-ignore`, `/* istanbul ignore … */`, `/* c8 ignore … */`                                                                                                                                   |
  | Go       | `//go:<directive>`, `//nolint:<linters>`, `// +build …`                                                                                                                                                                                                                                                                        |
  | Rust     | none: attributes such as `#[allow]` are code, not comments                                                                                                                                                                                                                                                                     |
  | Swift    | `// swiftlint:(disable\|enable)…`, `// swift-format-ignore…`                                                                                                                                                                                                                                                                   |
  | Kotlin   | `// ktlint-disable …`, `// @formatter:(off\|on)`                                                                                                                                                                                                                                                                               |
  | Python   | `# noqa(: codes)?`, `# type: ignore(\[codes\])?`, `# pragma: no cover`, `# pyright: …`, `# fmt: (off\|on\|skip)`, `# isort: …`, `# -*- coding: … -*-`                                                                                                                                                                          |
  | Shell    | `#!` on line 1, `# shellcheck (disable\|enable\|source)=…`, `# syntax=…` on line 1 of a Dockerfile                                                                                                                                                                                                                             |
  | YAML     | `#!` on line 1, `# yaml-language-server: …`, `# yamllint (disable\|enable)…`                                                                                                                                                                                                                                                   |
  | Any      | release-please markers, in the language's own comment syntax: `x-release-please-(version\|major\|minor\|patch)`, `x-release-please-start-(version\|major\|minor\|patch)`, `x-release-please-end`. Usually trailing, as in `version: 0.1.0 # x-release-please-version`. Skip them only when the repository uses release-please. |

- **License headers** the repository puts on every file, when it has one: a block comment or run of line comments that starts on line 1 (or line 2 after a shebang) and contains `Copyright` or `SPDX-License-Identifier`. Skip it only when most scanned files of that language start with the same header; otherwise it counts.

- **Doc comments, only when a lint the repository enables requires them** (the same check as step 1 of the skill: `public_member_api_docs`, `jsdoc/require-jsdoc`, pydocstyle `D1`, `missing_docs`, revive `exported`, SwiftLint `missing_docs`, detekt `UndocumentedPublic*`). Then skip every doc comment of that language: `///` and `/** */` in Dart, Swift, Kotlin, Rust (`//!` too), Java, C#; `/** */` in TS/JS; docstrings in Python; a comment that ends on the line before an exported Go declaration. The script cannot tell a required doc comment from an optional one without a full parser, so it errs toward skipping; the skill still deletes the optional ones by reading them. Set this with one constant per language (`skipDocComments`) and write in the ADR which lint set it. When no such lint is on, doc comments count like any other.

- **Python docstrings when the doc lint is off**: count the first string expression of a module, class, or function as a comment, over every line it spans. Find them with `ast`, not with a regular expression.

## 5. The scanner

Use the language's own tokenizer when the script runs in that language and it has one, because it already knows every string form:

- Dart: `package:analyzer` (`Scanner` over the source, then walk `precedingComments` of each token).
- TS/JS: the TypeScript compiler API (`ts.createScanner` with `skipTrivia: false`), if `typescript` is already a dependency.
- Python: `tokenize` (`COMMENT` tokens) plus `ast` for docstrings.
- Go: `go/scanner` with `scanner.ScanComments`.

Otherwise, and for the languages that are not the script's own, write a small scanner per family. It walks the source one character at a time and must handle:

**C-like (Dart, TS/JS, Go, Rust, Swift, Kotlin, Java, C, C#)**

- Line comment `//` to the end of the line; block comment `/* */`, nested only in the languages marked "nests" in section 3.
- Strings: `'` and `"`, with `\` escapes; Dart `'''` and `"""`; Dart raw strings (`r'…'`, `r"…"`, where `r` is not the end of an identifier), which have no escapes; Rust raw strings (`r"…"`, `r#"…"#`) and Swift/Kotlin `"""`; Go raw strings in backticks; TS/JS template literals in backticks.
- Interpolation: Dart `${ … }` in non-raw strings and TS/JS `${ … }` in template literals hold code, which can hold strings and comments of its own and nested braces. Scan it as code until the matching `}`.
- TS/JS regular expression literals: a `/` starts one when the last non-space character before it is empty or one of `( , = : [ ! & | ? { } ; + - * % < > ~ ^`. Inside it, `\` escapes the next character and `[ … ]` is a class in which `/` does not close. Otherwise `/` is a division.

**Hash (Python, Shell, Dockerfile, Makefile, TOML)**

- `#` starts a comment only at the start of a line or after whitespace (so `a#b` and `${#x}` are not comments in shell).
- `'` and `"` open strings anywhere; `\` escapes inside `"` only. Python `'''`/`"""` and prefixed strings (`r`, `b`, `f`, combinations) are strings. Shell here-documents (`<<EOF` … `EOF`, `<<-`, quoted delimiters) are text.

**YAML**

- `#` starts a comment only at the start of a line or after whitespace, outside a quoted scalar.
- A quote opens a scalar only where a value can start: at the start of the line or after `:`, `-`, `[`, `{`, `,`, or `?` (then whitespace). `don't` in a plain scalar does not open one. Inside `'…'`, `''` is an escaped quote.
- Block scalars (`key: |`, `key: >-`, `- |2`): the lines indented deeper than the line holding the header are text, so `# heading` in them is not a comment. The block ends at the first non-empty line indented no deeper.
- A block scalar under `run:` (GitHub Actions, and other CI keys that hold shell such as `script:` in GitLab CI or `command:` when the repository uses it) is shell: scan its lines with the hash scanner's rules.

A scanner that is unsure must count, not skip: a false comment fails a pull request that someone then reports, while a missed one is never found.

## 6. The baseline

`baseline.json` maps a path from the root to the number of comment lines that file is still allowed:

```json
{
  ".github/workflows/deploy.yaml": 12,
  "Dockerfile": 3
}
```

- Keys sorted, two-space indentation, a final newline, nothing else in the file.
- A file that is not in it is allowed zero. A missing or empty file means every file is allowed zero.
- It only goes down. Nothing in the script raises a number or adds a path, and the ADR says it is never edited up by hand.
- It holds counts, not line numbers, so moving code does not break it.

## 7. The command

Run from the root:

```sh
<run> <script> [--list | --update | --init] [path]
```

`path` is the scope, a file or a folder relative to the root. A file is in scope when its path equals the scope or starts with the scope plus `/`; `./` at the start and `/` at the end of the scope are ignored; an empty scope or `.` is the whole repository. `.github` does not match `.githubx/a.yaml`. Every mode takes the same scope.

| Mode       | Does                                                                                                                                                                                                           | Exit   |
| ---------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| (none)     | The check. See below.                                                                                                                                                                                          | 0 or 1 |
| `--list`   | Prints `<count>\t<path>` for every file in scope that has comment lines, sorted by path. Changes nothing.                                                                                                      | 0      |
| `--update` | For every baseline entry in scope: sets it to `min(found, allowed)` and drops it when found is zero. Entries out of scope are kept as they are. Never adds a path. Prints `Lowered <n> entries of <baseline>.` | 0 or 1 |
| `--init`   | Writes the baseline from the current counts of every file in scope. Refuses with exit 1 if the baseline already exists. Used once, by the rollout.                                                             | 0 or 1 |

The check compares, for every file that has comment lines or a baseline entry in scope, the count found with the count allowed:

- **Found more than allowed**: print to stderr `Comments are not allowed (see <ADR>):`, then one line per file, `  <path>: <found> comment lines, <allowed> allowed (lines <l1>, <l2>, …)`, then `Say it with a name or a test, and record a decision in <ADR folder>. The baseline only goes down: it is never raised by hand.` Exit 1.
- **Found fewer than allowed**: print to stderr `Comments were deleted, so the baseline can go down:`, one line per file, `  <path>: <found> comment lines, <allowed> allowed`, then ``Run `<run> <script> --update`.`` Exit 1. This keeps the baseline tight: a comment deleted today cannot come back tomorrow under the old number.
- **Equal everywhere**: print to stdout `No new comments. <total> comment lines left to delete.` Exit 0.

Both failures can print in one run; `--update` also reports added comments and exits 1 when there are any. Files are listed sorted by path. Exit 2 is reserved for "not at the root of a Git repository".

## 8. Tests

The tests run with the repository's test runner, in CI, before the check. They call the script's functions directly, not the process, so expose: the language of a path, whether a path is in scope, the comment lines of a source for a language, and the lowered baseline. Cover at least these, for each language the script maps, using small inline sources:

- **Language of a path**: each mapped extension and file name; a file with no language; every exclusion rule (one path each).
- **Scope**: empty and `.` mean everything; a folder with and without `./` and a trailing `/`; a file; a sibling folder with the same prefix is out.
- **Comments found**: a line comment, a trailing comment after code, a block comment over several lines (each line reported), a nested block comment where the language nests and its end where it does not, a doc comment when the doc lint is off.
- **Not comments**: a URL in a string (`'https://x.y'`); comment tokens inside every string form of the language (escaped quotes, triple quotes, raw strings that end at a backslash, template literals); a comment token inside interpolation inside a string, and a real comment after that string; regex literals in TS/JS that hold `'` or `/` in a class, and a division followed by a real comment.
- **Directives**: each directive of the table in section 4 is skipped; the same directive followed by a reason is counted.
- **Doc comments when the doc lint is on**: skipped, while a plain comment next to them is counted.
- **Hash languages**: `#` inside quotes and mid-word is not a comment; a shebang on line 1 is skipped; here-documents are text.
- **YAML**: whole-line and trailing comments; `#` in a URL with no space before it; a quote only opens at the start of a value (`color: '#fff' # c`, `- 'it''s' # c`, `run: echo don't # c` each have one comment); a block scalar's `## heading` is text; a `run: |` block's shell comment is counted and `"#x"` in it is not.
- **Lowered baseline**: entries in scope go to the smaller count and drop at zero; entries out of scope are kept; no path is added; with an empty scope every entry is lowered.
- **Generated header**: a file that starts with `// GENERATED CODE - DO NOT MODIFY` is skipped.

Name the tests by the rule they prove (`skips what is inside a string`), not by the input.

## 9. CI job

Add it to the CI the repository already uses, in that system's style: same file naming, same action or image versions, same toolchain setup step, same emoji or naming conventions in step names as the neighboring jobs.

For GitHub Actions, add `.github/workflows/comments.yaml` (or `.yml`, matching the others):

```yaml
name: comments

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

on:
  pull_request:
    paths:
      - "<one glob per scanned extension or file name>"
      - "<script folder>/**"
    branches:
      - <default branch>

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@<version the other workflows use>
      - <the toolchain setup the other workflows use, same version and cache>
      - <dependency install, only if the script or tests need packages>
      - name: Test the script
        run: <test command> <tests folder>
      - name: Check the comments
        run: <run> <script>
```

- The path filter lists every extension and file name of section 3 the repository has, and the script folder, so a change to the baseline or the scanner reruns it.
- The job has no input that skips it and no label that silences it.
- If the repository requires status checks on its default branch, tell the user the new check name to add; do not change branch protection yourself.

Other CI systems (GitLab CI, CircleCI, Bitrise, Codemagic, Buildkite): add one job with the same two steps, triggered on merge requests or pull requests. A repository with no CI: add the two steps to the local check the repository already has (a `Makefile` target, a `package.json` script, a `pre-commit` hook, a `melos` script) and say in the report that nothing enforces it on the server.

## 10. Decision records and agent instructions

**The rule.** Add an ADR to the repository's ADR folder (if there is none, create `adr/` with a `README.md` index in the docs folder the repository already has, `doc/` or `docs/`, or in `docs/`), titled "No comments in the code", in the format of the others or, for the first one:

- **Context**: how many comment lines the code had and the share of the code they were; the five kinds found (tautology, stale, excuse, guard, decision record) with one real example each from this repository; why a comment is a poor home for a decision (found only by whoever opens the right file, nothing checks it, one decision split over many files); which lints asked for comments.
- **Decision**: the code has no comments, and whether doc comments are kept (and which lint keeps them, if any); what a name and a test say, what `AGENTS.md` says, and that a why goes into an ADR; a shortcut gets an issue; the guards kept next to their code and that they stay in the baseline, so a new guard is said with a test or a name instead; the script, its baseline and that it only goes down, with paths; the CI job and that nothing silences it; that deleting the rest is the skill's job; the directives and generated files that are not counted, by name; the lints turned off (see below).
- **Consequences**: where the code starts (zero, or the count the baseline freezes and where); that a pull request adding a comment fails and running the script first tells it sooner; what is lost (hover text in the IDE when doc comments go, a reason next to a suppression) and what replaces it.

**Lints that ask for comments.** Turn off, in the root config, a lint that requires a comment the rule forbids, and name it in the ADR: `document_ignores` in Dart, ESLint `eslint-comments/require-description`, and none of the doc lints of section 4: when one is on, doc comments stay.

**Accepted suppressions.** If the cleanup deleted reasons that sat next to suppression directives, add a second ADR, "Accepted suppressions", with two tables: directives that are accepted (directive, where, why) and directives that are not (directive, where, what it hides, issue link). Link it from the first ADR. From then on, a comment above a directive that is not in the first table is an excuse.

**`AGENTS.md`.** Add a short paragraph where the repository describes its conventions: the code has no comments, link the ADR, give the check command, and say a failing check is fixed with the `no-comment` skill and never by raising the baseline.

## 11. Rollout

Do this after the cleanup of the skill has passed its own verification, and only once the user said yes.

1. Write the script, the tests, and the exclusions from sections 2 to 5. Run the tests until they pass.
2. Run `--list` on the whole repository. Read a sample of the hits of every language, including at least one file with strings full of `#` or `//`: each hit must be a real comment. Search for comments the scanner missed with the `rg` patterns of the skill. Fix the scanner and add a test for each mistake.
3. Run `--init` to write the baseline. It is empty if the cleanup reached zero; that is fine and the file still exists.
4. Run the check: it must pass.
5. Add the CI job, the ADR(s), the lint changes, and the `AGENTS.md` paragraph. Run the formatter and analyzer on the new files.
6. Prove the gate works: add a comment to a scanned file, run the check and see it fail with the right line, then remove it.
7. Commit as `ci: fail on new comments`, separate from the cleanup commit, so the gate can be reverted without the comments coming back.
8. Report: the script path, the languages it scans, the exclusions, the baseline total, and the check name to require on the default branch.
