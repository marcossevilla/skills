---
name: local-action-verification
description: >-
  Sets up a repository so any coding agent can run its GitHub Actions
  workflows locally with act and confirm CI passes before pushing. Use when
  the user wants to run GitHub Actions locally, verify CI before pushing or
  opening a PR, set up or use nektos/act, or add local CI verification
  instructions to AGENTS.md.
license: Apache-2.0
compatibility: Requires Docker and a repository with workflows in .github/workflows/.
allowed-tools: Bash Read Write
---

# Local Action Verification with act

Set up a repository so that any agent (or person) can run its GitHub Actions
workflows locally with [act](https://github.com/nektos/act) and confirm a
change passes CI before pushing.

## What You're Setting Up

1. **`install-act.sh`**: installs `act` if it's missing (Homebrew when
   available, upstream install script otherwise)
2. **`run-act.sh`**: runs `act` in the background and polls its log, so long
   runs don't hit agent command timeouts
3. **An `AGENTS.md` section**: tells agents working in the repo how to use
   the scripts

## Setup Steps

### Step 1: Copy the scripts into the repository

Copy [`scripts/install-act.sh`](scripts/install-act.sh) and
[`scripts/run-act.sh`](scripts/run-act.sh) from this skill into the target
repository at `./scripts/act/`, keeping their licence headers:

```
scripts/act/
├── install-act.sh
└── run-act.sh
```

Make them executable:

```bash
chmod +x scripts/act/install-act.sh scripts/act/run-act.sh
```

### Step 2: Add instructions to AGENTS.md

Append this section to the repository's `AGENTS.md` (create the file if it
doesn't exist):

````markdown
## Local CI Verification

Before pushing code or opening a PR, verify changes pass CI locally using `act`.

### Prerequisites

- Docker must be running
- If `act` is not installed, run: `bash scripts/act/install-act.sh`

### How to Verify

1. Read `.github/workflows/` to find the CI workflow and identify the job ID
2. Run the verification script:
   ```bash
   bash scripts/act/run-act.sh "push -j <JOB_ID>"
   ```
   With matrix: `bash scripts/act/run-act.sh "push -j <JOB_ID> --matrix <KEY>:<VALUE>"`
3. If the run fails, read the log output, fix the code, and re-run
4. After verification, clean up:
   ```bash
   rm -f act_output.log
   git checkout <any unintended file changes>
   ```

### Configuration

- Timeout: `ACT_TIMEOUT=900 bash scripts/act/run-act.sh "..."` (default: 600s)
- Poll interval: `ACT_POLL=15 bash scripts/act/run-act.sh "..."` (default: 10s)
- Custom image: pass `-P ubuntu-latest=node:20-bookworm` in the arguments for faster pulls
````

### Step 3: Update .gitignore

Append these entries to `.gitignore` if they aren't there already:

```
# act artifacts
act_output.log
.secrets
```

### Step 4: Tell the user the next steps

1. Docker must be installed and running wherever verification runs.
2. `act` installs on first use through `bash scripts/act/install-act.sh`.
3. If workflows need secrets, create a `.secrets` file (`KEY=VALUE`, one per
   line) and never commit it.
4. Commit the new scripts, the `AGENTS.md` section, and the `.gitignore`
   change.

## Troubleshooting

- **Docker not running:** `act` needs the Docker daemon. Start it and re-run.
- **Docker Hub rate limits** (`Too Many Requests`, `pull access denied`): run
  `docker login`, then re-run.
- **Slow or failing image pulls:** the default
  `catthehacker/ubuntu:act-latest` image is large. For Node-only workflows,
  pass `-P ubuntu-latest=node:20-bookworm` (about 1GB).
- **Apple Silicon:** if amd64-only images crash or hang, add
  `--container-architecture linux/amd64` to the act arguments.
- **Secrets:** jobs that read `${{ secrets.* }}` fail without them. Pass
  `--secret-file .secrets` in the act arguments.
- **Files changed after a run:** `act` runs as root inside the container and
  can touch mounted files such as lockfiles. Revert them with `git checkout`.
- **Timeouts or hangs:** raise `ACT_TIMEOUT`, check the last step in
  `act_output.log`, and kill stale containers with
  `docker ps -q --filter name=act- | xargs docker kill`. The first run can
  take 10+ minutes while the image downloads.
- **Service containers:** `act` has
  [limited support](https://github.com/nektos/act#known-issues) for
  `services:`. Start the service with `docker run` before the act run, then
  stop it afterwards.
