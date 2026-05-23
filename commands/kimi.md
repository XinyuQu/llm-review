---
description: Adversarial code review of your current changes by Kimi (Moonshot).
argument-hint: "[base-git-ref] [--staged] [--wait|--background]  (defaults to background for non-tiny diffs)"
allowed-tools: Bash(node:*), Bash(git:*), AskUserQuestion
---

Get an adversarial code review from **Kimi** of the current changes.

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
node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" review --provider kimi [--base <ref>] [--staged] [--diff-only]
```

Then present Kimi's review to the user **verbatim** — do not soften, summarize,
or re-rank its findings. It is an independent second opinion; preserve its
severities and verdict. If the command errored (missing API key, no changes,
etc.), relay the error and point the user to `/llm-review:setup`.

## Background path

Launch the review with `Bash(run_in_background: true)`:

```
node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" review --provider kimi --background [--base <ref>] [--staged] [--diff-only]
```

Do **not** call `BashOutput` and do **not** wait for completion in this turn.
The engine writes a job file under `.claude/llm-review-jobs/<id>.json` and prints
`JOB <id>` as its first stdout line — but you do not need to surface the id
yourself. Tell the user:

> Kimi review started in the background. Check progress: `/llm-review:jobs`
> (or `/llm-review:jobs <id>` once you see it listed).
