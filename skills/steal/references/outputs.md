# Output templates

Use these for Phase 6. Every template describes the target only: no source
names, links, or credits. Run the scan from SKILL.md on every draft before
saving or posting it.

## Contents

- [Shared task fields](#shared-task-fields)
- [Plan doc](#plan-doc)
- [GitHub epic with sub-issues](#github-epic-with-sub-issues)
- [PRs](#prs)

## Shared task fields

Every task, whether it ends up in a plan, an issue, or a PR, has:

| Field      | Meaning                                                         |
| ---------- | --------------------------------------------------------------- |
| ID         | `T1`, `T2`, … in plans; issue numbers once posted               |
| Pattern    | the kept pattern it belongs to (one pattern per task)           |
| Goal       | one sentence: what is true once this is merged                  |
| Changes    | target files to add or edit, with a short snippet when it helps |
| Done when  | checks that prove it works (tests, commands, CI job)            |
| Depends on | task IDs that must merge first, or `none`                       |
| Mode       | `parallel` (can start now) or `stacked on Tn` (branches off Tn) |
| Size       | `S` (< 100 lines), `M` (< 300), `L` (split it further)          |

An `L` task is a sign to split. Aim for tasks a reviewer can read in one
sitting.

## Plan doc

Ask where to save it. Default to `docs/plans/<topic>.md`, using the
target's existing plans folder if it has one.

````markdown
# <Topic>

<Two or three sentences: the target's current gaps and what this plan
changes. No mention of where the ideas came from.>

## Patterns

| Pattern | Why                      | Tasks  |
| ------- | ------------------------ | ------ |
| <name>  | <problem it solves here> | T1, T2 |
| <name>  | <problem it solves here> | T3     |

## Order

```mermaid
graph LR
  T1 --> T2
  T3
```

- Start now (parallel): T1, T3
- Stacked: T2 on T1

## Tasks

### T1 · <Goal as a title>

- **Pattern:** <name>
- **Depends on:** none
- **Mode:** parallel
- **Size:** S

<What to change and why, in target terms.>

```<lang>
<snippet written for the target>
```

**Done when:**

- [ ] <check>
- [ ] <check>

### T2 · <Goal as a title>

- **Pattern:** <name>
- **Depends on:** T1
- **Mode:** stacked on T1
- **Size:** M

…
````

## GitHub epic with sub-issues

Confirm the repo (`gh repo view --json nameWithOwner`) and the labels to use
before creating anything. Show the user the epic and sub-issue titles first.

1. Create one issue per task. Its body is the task section from the plan
   template, with `Depends on` written as `Blocked by #<n>` once the
   blocking issue exists. Create blocking tasks first so their numbers are
   known.

   ```bash
   gh issue create --title "<goal>" --body-file task-T1.md
   ```

2. Create the epic. Its body is the plan's intro, patterns table, and order
   section, with a task list of the sub-issues:

   ```bash
   gh issue create --title "<Topic>" --body-file epic.md
   ```

3. Link each task as a sub-issue of the epic. The API takes the issue's
   database `id`, not its number:

   ```bash
   child_id="$(gh api "repos/{owner}/{repo}/issues/<child-number>" --jq .id)"
   gh api -X POST "repos/{owner}/{repo}/issues/<epic-number>/sub_issues" \
     -F sub_issue_id="$child_id"
   ```

4. Record blockers with GitHub's issue dependencies when the repo supports
   them, and keep the `Blocked by #<n>` line in the body either way:

   ```bash
   blocker_id="$(gh api "repos/{owner}/{repo}/issues/<blocker-number>" --jq .id)"
   gh api -X POST \
     "repos/{owner}/{repo}/issues/<blocked-number>/dependencies/blocked_by" \
     -F issue_id="$blocker_id"
   ```

Report the epic URL and the list of sub-issues with their mode.

## PRs

Only when the user asks. Implement one task per PR, in dependency order.

- Follow the target's conventions: branch names, Conventional Commits or
  whatever `git log` shows, PR template, checks.
- **Parallel tasks:** branch each from the default branch.
- **Stacked tasks:** branch from the task it depends on. Use the `gh-stack`
  skill to create, push, and rebase the stack when it is available.
- Run the target's checks (tests, analyze, format, lint) before opening each
  PR, and keep each one green on its own.
- PR body: the task's goal, the changes, and how it was checked. Link the
  epic sub-issue (`Closes #<n>`) when one exists.
- Commit messages and PR text follow the same rule as every artifact:
  describe the change, not where the idea came from.

Report each PR URL with its base branch so the user can see the stack.
