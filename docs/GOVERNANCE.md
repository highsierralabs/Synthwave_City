# Repository governance

This repository follows the git governance baseline, version 1.1
(https://github.com/highsierralabs/Git_Governance/blob/main/BASELINE.md). Its thirteen
rules and its rules for parallel work apply as written. This page records the settings
it leaves open and what this repository adds. How to work on the city is in
[Agents.md](../Agents.md).

| Setting | Value |
|---|---|
| Branch cycle | Direct commits on `main` |
| Who commits, and when | Agents commit small and often as milestones finish. During a parallel wave only the orchestrator commits |
| Commit unit | One finished milestone or task |
| Id scheme | None enforced. A subject may open with its plan, for example `T11 M6:` |
| Attribution | Off |
| Tag scheme | None in use |
| Line endings | LF-normalized (`* text=auto eol=lf`) |
| Gate command | `npm run check`, with `npm run plans:check` |
| Who pushes, and when | Only when the operator asks |
| A push publishes | Yes. Every push to `main` rebuilds the city and redeploys it to GitHub Pages |
| Gate-then-amend | Off |
| Parallel work | Shared tree. Each plan's `owns` list is its set of paths (`Agents.md`) |

## Hooks

The hooks live in `.githooks/` and are switched on once per clone:

    git config core.hooksPath .githooks

They validate only. They never stage, write or commit.

- `commit-msg` refuses a message with a non-ASCII byte, a subject over 72 characters, a
  second line that is not blank, or AI attribution. Detail that does not fit the subject
  goes in the body.
- `pre-push` refuses a push that would not fast-forward, a deleted ref, a moved tag and
  a lightweight tag. Because a push publishes, it then scans the tracked files being
  pushed for user-home paths, this machine's name and account name, tailnet names and
  addresses, hardware addresses, private keys and credentials.

The commits before adoption stay as they are, including the subjects longer than 72
characters. `adopted` in `.githooks/governance.conf` marks the point from which
messages are checked.

## Additions

- Every change goes through the plan that owns its path (`Agents.md`, Plan files).
- `main` is protected on GitHub against force-push and deletion.
