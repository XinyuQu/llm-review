---
description: Adversarial code review of your current changes by Cursor (cursor-agent CLI, read-only).
argument-hint: "[base-git-ref] [--staged] [--wait|--background]  (defaults to background for non-tiny diffs)"
allowed-tools: Bash(node:*), Bash(git:*), AskUserQuestion
---

Get an adversarial code review from **Cursor** via its `cursor-agent` CLI. This
runs in read-only `ask` mode and uses your Cursor subscription (or
`CURSOR_API_KEY`); it cannot edit your repo.

Raw slash-command arguments: `$ARGUMENTS`

Parse `$ARGUMENTS` into the engine command (build as separate args, never splice
the raw string into a shell line):

- first bare word not starting with `-` → base git ref, pass as `--base <ref>`
- `--staged` → review staged changes only
- `--diff-only` → restrict the reviewer to the diff (don't let it read other repo files), pass as `--diff-only`
- `--wait` → execution mode (don't pass to engine; foreground)
- `--background` → execution mode (don't pass to engine; background)

## Execution mode

Reviews against large diffs legitimately take several minutes. Default to
background so the Claude Code session is not blocked.

1. If `$ARGUMENTS` contains `--wait`: foreground, skip the question.
2. If `$ARGUMENTS` contains `--background`: background, skip the question.
3. Otherwise, estimate diff size first, then ask:
   - Run `git diff --shortstat` (or `git diff --shortstat --staged` if
     `--staged`, or `git diff --shortstat <base>...HEAD` if a base was given).
   - Tiny (≤2 files changed and no large directory rewrite) → recommend wait.
   - Otherwise → recommend background.
   - Call `AskUserQuestion` **once** with two options, recommended first and
     suffixed with `(Recommended)`:
     - `Wait for results`
     - `Run in background`

## Foreground path

Run synchronously:

```
node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" review --provider cursor [--base <ref>] [--staged] [--diff-only]
```

Then present Cursor's review to the user **verbatim** — do not soften,
summarize, or re-rank its findings. It is an independent second opinion;
preserve its severities and verdict. If the command errored (e.g. `cursor-agent`
not installed or not logged in), relay the error and point the user to
`/llm-review:setup`.

## Background path

Launch with `Bash(run_in_background: true)`:

```
node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" review --provider cursor --background [--base <ref>] [--staged] [--diff-only]
```

Do **not** call `BashOutput` and do **not** wait for completion in this turn.
Tell the user:

> Cursor review started in the background. Check progress: `/llm-review:jobs`
> (or `/llm-review:jobs <id>` once you see it listed).
