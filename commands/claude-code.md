---
description: Adversarial code review of your current changes by Claude, independent of this session (CLI subscription or Anthropic API).
argument-hint: "[base-git-ref] [--staged] [--wait|--background]  (defaults to background for non-tiny diffs)"
allowed-tools: Bash(node:*), Bash(git:*), AskUserQuestion
---

Get an adversarial code review from **Claude** as an independent reviewer (its
own `claude` CLI subscription run, or a separate Anthropic API call) —
deliberately not the Claude Code session you are talking to.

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
node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" review --provider claude [--base <ref>] [--staged] [--diff-only]
```

Then present the review to the user **verbatim** — do not soften, summarize,
or re-rank its findings. Preserve its severities and verdict. If the command
errored (e.g. not configured or no changes), relay the error and point the user
to `/llm-review:claude-code-setup`.

## Background path

Launch with `Bash(run_in_background: true)`:

```
node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" review --provider claude --background [--base <ref>] [--staged] [--diff-only]
```

Do **not** call `BashOutput` and do **not** wait for completion in this turn.
Tell the user:

> Claude review started in the background. Check progress: `/llm-review:jobs`
> (or `/llm-review:jobs <id>` once you see it listed).
