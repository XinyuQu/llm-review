---
description: Adversarial code review of your current changes by Cursor (cursor-agent CLI, read-only).
argument-hint: "[base-git-ref] [--staged]  (optional; defaults to uncommitted changes)"
allowed-tools: Bash(node:*)
---

Get an adversarial code review from **Cursor** via its `cursor-agent` CLI. This runs in read-only `ask` mode and uses your Cursor subscription (or `CURSOR_API_KEY`); it cannot edit your repo.

Parse `$ARGUMENTS` and build the command from **separate arguments** (never splice the raw string into a shell line):
- first bare word not starting with `-` → base git ref, pass as `--base <ref>`
- `--staged` → review staged changes only
- nothing → uncommitted changes vs HEAD

Run exactly:

```
node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" review --provider cursor [--base <ref>] [--staged]
```

Then present Cursor's review to the user **verbatim** — do not soften, summarize, or re-rank its findings. It is an independent second opinion; preserve its severities and verdict. If the command errored (e.g. `cursor-agent` not installed or not logged in), relay the error and point the user to `/llm-review:setup`.
