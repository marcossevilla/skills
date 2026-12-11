---
name: dart-monorepo-structure
description: >-
  Audits the folder layout of a Dart or Flutter monorepo and suggests changes,
  one optional suggestion at a time: packages/ for shared code and apps/ for
  deployables, reusable code stuck inside an app, packages that are really
  apps, subgroups for a large packages/ folder, Pub Workspace adoption, shared
  dependency versions, and packages left out of the workspace. Each suggestion
  comes with a before and after tree, pubspec snippets, and pros and cons, and
  nothing moves until the user approves it. Use when asked to review,
  organize, restructure, or clean up a Dart or Flutter repo with several
  packages, when asked where a package or app should live, whether to adopt
  Pub Workspaces or move off Melos-only setups, when a root AGENTS.md or
  CLAUDE.md has grown package-specific rules, or when a single-app repo is
  about to get a second package. Don't use for non-Dart monorepos or to create
  a monorepo from scratch.
license: MIT
compatibility: >-
  A git repository with Dart or Flutter packages. Needs git, dart (or flutter),
  and rg; uses fvm when the repo has a .fvmrc.
allowed-tools: Bash Read Edit Write
---

# Dart monorepo structure

Placement problems pile up quietly: reusable code stuck in one app, packages
that are really apps, members left out of the workspace for reasons nobody
wrote down, tooling that differs from repo to repo. This skill reads the
repo's layout, suggests a clearer one, and moves things only when the user says
yes.

Read [reference.md](references/reference.md) for the role signals, layout
trees, workspace snippets, and the list of places a move has to update.

## Rules

- **Suggest, don't judge.** A layout that differs from the one below is not a
  failure. Every change is a separate, optional suggestion the user can turn
  down.
- **Report first.** Run Steps 1 to 6 without changing a file, then report and
  stop (Step 7).
- **Nothing changes without a yes.** Apply only the suggestions the user
  approved. A suggestion the user didn't answer counts as a no.
- **Keep the tooling working.** After every applied change, `dart pub get` and
  `dart analyze` pass with the repo's own tooling (Pub Workspace, Melos, or
  plain per-package `pub get`). Don't switch tooling as part of a move.
- **Use the repo's SDK.** Use `fvm dart` and `fvm flutter` when the repo has a
  `.fvmrc`, and `flutter pub get` for packages that depend on Flutter.
- **Out of scope:** enforcing which package may depend on which, non-Dart
  packages in the same repo (mention them, don't move them), and creating a
  monorepo from scratch.

## Step 1: Find the current setup

Read `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, the README, and
`.github/workflows/` first: they often say why a folder is where it is.

1. **Tooling.**
   - Pub Workspace: the root `pubspec.yaml` has a `workspace:` list, and
     members set `resolution: workspace`.
   - Melos: a `melos.yaml`, or a `melos:` key in the root `pubspec.yaml`
     (Melos 7). Note its `packages:` globs and its `scripts:`.
   - Neither: every package runs its own `pub get`.
   - The lowest Dart SDK constraint across packages, and the `.fvmrc` version.
2. **Packages.** List every `pubspec.yaml` the repo tracks:

   ```sh
   git ls-files '*pubspec.yaml' | rg -v '(^|/)(\.dart_tool|build|ephemeral)/'
   ```

   For each one, record how the root includes it: by an explicit path in
   `workspace:`, by a glob (in `workspace:` or Melos `packages:`), or not at
   all.
3. **Dependents.** For each package, list the packages that depend on it:
   `path:` dependencies, and dependencies by name inside a workspace. Read
   `dependencies` and `dev_dependencies` separately: a package used only as a
   dev dependency (a lint or test helper package) is still shared.
4. **Roles.** Give each package one role from the signals in the
   [role table](references/reference.md#roles): app, site, CLI (published or
   internal), library, plugin family member, example, lint or config package,
   test package, template or brick, or tool. When the signals disagree, say so
   and pick the role its dependents imply.
5. **Memory files.** List the instructions agents load:

   ```sh
   git ls-files | rg '(^|/)(AGENTS|CLAUDE|GEMINI)\.md$|copilot-instructions\.md$|\.cursor/rules/'
   ```

   Note where each one lives, how `CLAUDE.md` relates to `AGENTS.md` (a
   symlink, an `@AGENTS.md` import, or a copy), and which sections of a root
   or app file are about one package only.

Write down a short profile: tooling, SDK range, members, memory files, and a
table of package, path, role, dependents, and workspace status.

## Step 2: Suggest a layout

Pick a target layout from the roles, not from the current folder names:

- `packages/` holds code other packages depend on, and anything published to
  pub.dev. A published CLI is a package.
- `apps/` holds deployables: Flutter apps, servers, internal tools that ship.
  Split out `clis/` (internal CLIs) or `sites/` (docs and web sites) only when
  there are several of them.
- A library-only repo gets no `apps/`. Its packages can stay at the root or in
  `packages/`.
- These are valid places, and are never "misplaced": `examples/` or a
  package's `example/`, lint and config packages, `tests/` or `e2e/`,
  `templates/` or `bricks/`, and `tools/` or `tool/`.

Keep the names the repo already uses when they mean the same thing (`app/`
for a single app, `pkgs/`, `libs/`). Suggest a rename only when the current
names hide the published versus deployed split.

A single-app repo that has no other packages yet needs no layout change. Say
so, and say what to do when the second package arrives.

## Step 3: Find misplaced code

Look for three cases:

- **Shared code inside an app.** A package nested in an app folder
  (`apps/<app>/packages/<name>`) that a second package or app depends on.
  Suggest moving it to `packages/`.
- **App-only code inside an app.** A nested package only its own app uses
  stays where it is. Don't suggest moving it until a second user appears.
- **A package that is really an app.** Something in `packages/` with
  `publish_to: none`, a `main.dart` with platform folders or a server
  entrypoint, and no dependents. Suggest moving it to `apps/`.

Also flag reusable code that isn't a package at all only when another package
already copies it. Name the files and the copy; don't hunt for every helper.

## Step 4: Suggest subgroups

Once `packages/` holds about a dozen packages, or names already share a
prefix, suggest grouping them in subfolders:

- **Plugin families:** `packages/<plugin>/<plugin>`,
  `<plugin>_platform_interface`, `<plugin>_web`, `<plugin>_android`, ...
- **Layers:** `packages/core/` and `packages/feature/`, when the packages
  already split that way.

Suggest the grouping the names already imply. Don't invent layers.

## Step 5: Scope the memory files

Agents load the memory file of every folder they work in, from the root down.
A root file that holds one package's rules feeds them to every agent working
anywhere, and leaves them behind when the package moves. Suggest:

- **The root file keeps what holds everywhere:** the layout, the tooling and
  its commands, repo-wide conventions, and a short list of the packages with
  their own file.
- **Each package gets its own file** for what only it needs: its commands,
  flavors, release steps, generated code, quirks. Move those sections out of
  the root (or the app's file) into `<package>/AGENTS.md`, and link the root
  to it.
- **Pair it the way the repo already does.** When the root `CLAUDE.md` is a
  symlink to or imports `AGENTS.md`, do the same in each package. Without a
  pattern, use `AGENTS.md` with a `CLAUDE.md` that holds `@AGENTS.md`.

Move text, don't rewrite it, and leave a package without a file when the root
says nothing specific about it. Show the sections that move in the report, as
a before and after outline of each file. See the
[example](references/reference.md#memory-files).

## Step 6: Optional tooling suggestions

Offer each of these on its own, skipping the ones that already hold:

1. **Pub Workspace adoption.** Skip it, and say why, when something blocks it:
   - a package's SDK constraint is below Dart 3.6, and raising it isn't the
     user's call to make here
   - SDK constraints differ between members in a way one resolution can't
     satisfy
   - an app builds with Flutter flavors (`--flavor`)
   - Melos scripts would need rewriting (Melos 7 requires a workspace and moves
     its config into the root `pubspec.yaml`)

   Otherwise show the root `workspace:` list and the `resolution: workspace`
   line for each member, from the
   [snippets](references/reference.md#pub-workspace).
2. **Shared dependency versions.** When two or more packages pin the same
   dependency to different constraints, suggest one place for the version: the
   Melos `bootstrap` `dependencies` when the repo uses Melos, otherwise one
   constraint repeated in each member, kept in sync by a single resolution in
   the workspace.
3. **Notes for packages left out.** For each package the workspace or Melos
   globs don't include, suggest a line saying why, in the root README or a
   file such as `tool/non_workspace_packages.md`. When it was left out by
   accident, suggest adding it instead.

## Step 7: Report and stop

Give the report in your reply, in this order:

1. **Current setup:** the profile from Step 1.
2. **Suggestions:** number them. For each one:
   - what changes and why, in one or two sentences
   - a before and after tree of only the folders that change
   - the pubspec snippets that change (`workspace:`, `path:` dependencies,
     `resolution:`)
   - pros and cons, and the files that also change (CI, imports, docs,
     memory files)
3. **Left as is:** places that look odd but stay, with the reason (an app-only
   nested package, an example, a deliberate exclusion).

End with a question, using the agent's question tool when it has one: which
suggestions to apply, and in what order. Stop there.

## Step 8: Apply, one suggestion at a time

For each approved suggestion, in the order the user gave:

1. Check the tree is clean (`git status --porcelain`), so each suggestion is
   its own commit.
2. Move folders with `git mv`, so history follows them.
3. Update everything that points at the old path, using the
   [checklist](references/reference.md#what-a-move-touches): `path:`
   dependencies in every pubspec (relative paths change on both sides), the
   `workspace:` list or Melos globs, relative imports and `part` paths that
   cross package folders, `analysis_options.yaml` includes, CI `paths:` and
   `working-directory:`, Dependabot `directory:`, coverage config, scripts,
   docs, and memory files. Find them with `rg -F '<old/path>'`. A package's
   own memory file moves with it; when its rules still sit in the root or the
   app's file, move them into the package with it.
4. Verify with the repo's tooling: `dart pub get` (or `flutter pub get`, or
   `melos bootstrap`) and `dart analyze` in every package the change touched,
   then the tests of those packages.
5. Commit, for example `refactor: move date_utils to packages/`. Then start
   the next suggestion.

If a check fails and the fix isn't a path the move missed, revert the
suggestion (`git reset --hard` to the commit before it, after asking) and
report why.

When all approved suggestions are applied, list the commits, the checks that
passed, and anything left for the user, such as a pub.dev `repository:` URL
or a branch protection rule that names an old path.
