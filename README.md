# Skills

Agent skills for Dart, Flutter, and GitHub workflows. Each skill is a folder
with a `SKILL.md` that tells a coding agent when to use it and what to do.

## Install

As a [Claude Code plugin](https://code.claude.com/docs/en/plugins), from
inside Claude Code:

```
/plugin marketplace add marcossevilla/skills
/plugin install marcossevilla@marcossevilla-skills
```

On Claude Code 2.1.275 or later, one step does both:

```
/plugin install marcossevilla --marketplace marcossevilla/skills
```

Skills are namespaced by the plugin, for example `/marcossevilla:preflight`.

With the [Skills CLI](https://github.com/vercel-labs/skills):

```sh
npx skills add marcossevilla/skills
```

Or copy a folder from `skills/` into your agent's skills directory, such as
`.claude/skills/` or `.agents/skills/`.

## Skills

| Skill                                                                              | What it does                                                                                                                                                      |
| ---------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [dart-monorepo-structure](skills/dart-monorepo-structure/SKILL.md)                 | Audits the folder layout of a Dart or Flutter monorepo and suggests moves, Pub Workspace adoption, and shared dependency versions, one approved change at a time. |
| [dart-package-scout](skills/dart-package-scout/SKILL.md)                           | Finds code in a plan or diff that the Dart SDK or a vetted package already provides, and recommends whether to use it.                                            |
| [dart-typed-models](skills/dart-typed-models/SKILL.md)                             | Replaces records, long parameter lists, raw JSON maps, and `dynamic` with model classes, while writing code or as an audit.                                       |
| [flutter-plugin-pigeon-migration](skills/flutter-plugin-pigeon-migration/SKILL.md) | Migrates a Flutter plugin from hand-written `MethodChannel`s to Pigeon.                                                                                           |
| [local-action-verification](skills/local-action-verification/SKILL.md)             | Sets up a repository to run its GitHub Actions locally with `act` before pushing.                                                                                 |
| [no-comment](skills/no-comment/SKILL.md)                                           | Sorts the comments in a repository, deletes the ones that add nothing, and moves decisions into docs or issues after review.                                      |
| [preflight](skills/preflight/SKILL.md)                                             | Checks a Flutter app before an App Store or Play Store release and reports OK, WARN, or FAIL with a fix for each check.                                           |
| [release-please](skills/release-please/SKILL.md)                                   | Sets up or checks release-please for versioning, changelogs, GitHub releases, and pub.dev publishing.                                                             |
| [steal](skills/steal/SKILL.md)                                                     | Studies other projects, picks the patterns worth borrowing, and turns the approved ones into a plan, an epic, or stacked PRs.                                     |
| [swift-package-manager-migration](skills/swift-package-manager-migration/SKILL.md) | Migrates a Flutter app or plugin from CocoaPods to Swift Package Manager.                                                                                         |

Each `SKILL.md` lists what the skill needs (tools such as `rg`, `gh`, or
Docker) in its `compatibility` field.

## Layout

```
skills/<name>/
├── SKILL.md              # Frontmatter (name, description, license, compatibility) and instructions
├── reference.md          # Optional detail the skill reads on demand
├── references/           # Same, when there is more than one file
├── scripts/              # Optional scripts the skill copies or runs
└── evals/
    ├── evals.json        # Prompts with the expected output and expectations to grade
    ├── trigger_evals.json # Queries that should or should not trigger the skill
    └── files/            # Sample projects the evals run against
```

Not every skill has every folder.

## Contributing

- Keep the folder name and the `name` field in `SKILL.md` the same.
- The `description` decides when an agent picks the skill. Say what it does,
  when to use it, and when not to.
- Put long tables, templates, and per-platform detail in a reference file and
  link to it from `SKILL.md`.
- Add or update evals when a change alters what the skill should do.
- Use [Conventional Commits](https://www.conventionalcommits.org/).

CI runs [skills_lint](https://pub.dev/packages/skills_lint) on every push and
pull request to `main`. Run it locally with:

```sh
dart pub global activate skills_lint
dart pub global run skills_lint --skills-directory skills
```

## License

[MIT](LICENSE), except
[local-action-verification](skills/local-action-verification), which is
Apache 2.0 (see its [LICENSE](skills/local-action-verification/LICENSE)).
