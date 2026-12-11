---
name: steal
description: >-
  Studies one or more other projects, pulls out the patterns and practices
  worth borrowing, judges how well each is built, walks the user through how
  each would fit the current project, and turns the approved ones into a plan
  doc, a GitHub epic with sub-issues, or small stacked PRs that read as the
  project's own design. Use when the user wants to learn from, borrow from,
  copy, or "steal" ideas from another repo, asks "what can we take from X",
  "how does Y do this and should we", or points at a repo or folder as a
  reference to improve the current one.
license: MIT
compatibility: >-
  Runs inside a git repository (the target). Needs git; GitHub sources and
  the epic output need an authenticated gh CLI.
allowed-tools: Bash Read Write
---

# Steal

> Good artists copy, great artists steal.

Copying brings over another project's code, names, and quirks. Stealing
takes the idea behind it and rebuilds it so it looks like it was always
part of your project. This skill does the second.

The project you run it in is the **target**. The projects you learn from are
the **sources**. Change only the target, and only after the user approves.

## Phase 1: Gather inputs

Collect:

- **Sources:** one or more local paths, `owner/repo`, or GitHub URLs. Ask if
  none were given.
- **Focus (optional):** an area such as "CI and releases" or "how they test
  blocs". With a focus, look only there. Without one, scan broadly (Phase 3).

Shallow-clone remote sources into a temp folder and remove it at the end:

```bash
STEAL_DIR="$(mktemp -d)"
gh repo clone owner/repo "$STEAL_DIR/repo" -- --depth 50
```

Use `--depth 50`, not 1: Phase 4 reads recent history to check that a
pattern is alive. Treat sources as read-only.

## Phase 2: Learn the target first

Before reading any source, learn the target well enough to tell what it
already does and what would fit:

- `AGENTS.md`, `CLAUDE.md`, `README.md`, contributing docs
- manifests (`pubspec.yaml`, `package.json`, …), lint and format config
- folder layout, test layout, `.github/workflows/`, scripts
- recent `git log` for commit style and how changes are usually sized

Write down a short profile: stack, conventions, what is already solved,
and obvious gaps. Every later judgment depends on it.

## Phase 3: Scan the sources

With a focus, search only that area. Without one, go through these
categories and stop at the strongest few per category:

| Category      | Look for                                                       |
| ------------- | -------------------------------------------------------------- |
| Architecture  | layering, module boundaries, error handling, dependency wiring |
| Testing       | test layout, helpers and fixtures, coverage gates, golden/e2e  |
| Tooling & CI  | workflows, caching, release automation, checks before merge    |
| Docs & agents | `AGENTS.md`, ADRs, templates, skills, contributor guides       |
| DX            | scripts, Makefiles, codegen, local setup, hooks                |

A candidate is worth noting when it solves a problem the target has (or
will soon have) and the target doesn't already solve it as well. Skip
anything tied to the source's own domain, tiny style preferences, and
patterns the target's stack can't use.

## Phase 4: Judge each candidate

A pattern that is popular in the source is not always well built. Before
showing it to the user, review the source's version the way you would
review a PR: use the `code-review-and-quality` skill when it is available,
or check the same things by hand:

- **Correct:** does it work, including edge cases and failure paths?
- **Alive:** is it used, tested, and touched in recent history
  (`git log -- <path>`), or is it half-abandoned?
- **Simple:** is the complexity worth what it gives?
- **Fit:** does it suit the target's stack, conventions, and size? A
  pattern built for a 200-package monorepo can be wrong for a single
  package.
- **Cost:** how many files does adopting it touch, and what does it need
  first?

Drop the weak ones. Keep a shortlist of about 8 at most (fewer with a focus)
and order it by value to the target, cheapest first among equals.

Check the source's license. Taking an idea is fine under any license, but
copying a substantial block of code is not. Plan to rewrite, not paste.

## Phase 5: Walk the user through each pattern

This is the core of the skill. The user decides here, so give them enough to
judge how the change fits, not a summary to skim.

First show the shortlist as a one-line-per-pattern overview. Then present
the patterns **one at a time**, each in this shape:

````markdown
### <n>/<total> · <Pattern name>

**Problem it solves here:** <the gap in the target, in target terms>

**How the source does it** (`<source>/<path>`):

```<lang>
<short, real excerpt from the source>
```

**Judgment:** <strengths and weaknesses found in Phase 4>

**How it would fit here:**

```<lang>
<sketch rewritten for the target: target names, paths, conventions>
```

- Files touched: <target paths>
- Depends on: <other patterns or prerequisites, or "nothing">
- Cost / risk: <small / medium / large, and why>

Keep, drop, or change?
````

Use code snippets on both sides. They show the fit much better than prose.
Naming the source and its paths is fine here: the walkthrough is where the
user checks that the pattern is real and well built.

Wait for an answer before the next pattern. Record each decision, plus any
changes the user asks for. If the user changes a pattern, update the
"fits here" sketch and confirm it before moving on.

When the walkthrough ends, show the list of kept patterns with their
dependencies and ask which output to produce, unless the user already
named one.

## Phase 6: Produce the output

Offer these, and produce only what the user picks:

1. **Plan doc:** a local Markdown file, split into atomic tasks with
   dependencies, blockers, and parallel/stacked marked.
2. **GitHub epic:** a parent issue with one sub-issue per task, with the
   same split and dependencies.
3. **PRs:** only when the user asks. Implement each task as its own small
   PR.

Templates and commands for each are in
[references/outputs.md](references/outputs.md). Read it before writing
anything.

### Keep every change small

Patterns are separate decisions, so keep them separate in every output:

- Each kept pattern becomes one or more tasks. Never merge two patterns into
  one task, issue, or PR.
- Split a pattern into several tasks when one PR would be hard to review
  alone (for example, "add the helper" before "move tests to the helper").
- Mark each task **parallel** (no unfinished dependency, can start now) or
  **stacked** (builds on another task's branch). Stack only when a task
  truly needs the code of the one before it.
- For stacked PRs, use the `gh-stack` skill when available.

### Write as the target, never as the source

Artifacts must read as the target's own design. No artifact, whether plan,
issue, PR title or body, commit message, code comment, or file name, may
name, link to, or credit a source. That means no "inspired by", "like X
does", "ported from", or "found while reviewing Y".

- Describe each change by the target's problem and the chosen solution.
- Rewrite snippets with target names, paths, and conventions. Never paste
  source code as-is.
- Before writing or posting anything, scan the draft for the source's name,
  owner, URLs, package names, and identifiers or paths that exist only in
  the source, and rewrite any hits:

  ```bash
  rg -i -n '<source-name>|<owner>|<distinct-identifier>' <draft-file>
  ```

## Phase 7: Clean up

Remove the temp clones (`rm -rf "$STEAL_DIR"`), then tell the user where the
output is (file path, epic URL, or PR URLs).

## Red flags

- Writing a plan, issue, or PR before the user has walked through the
  patterns
- Presenting several patterns in one message and asking for one answer
- Recommending a pattern without reading its source code and history
- One task, issue, or PR that covers two patterns
- Any source name, link, or "inspired by" in an artifact
- Large blocks of source code copied into the target
