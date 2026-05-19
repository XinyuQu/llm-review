---
description: Adversarial code review of your current changes by Claude, independent of this session (CLI subscription or Anthropic API).
argument-hint: "[base-git-ref] [--staged]  (optional; defaults to uncommitted changes)"
allowed-tools: Bash(node:*)
---

Get an adversarial code review from **Claude** as an independent reviewer (its own `claude` CLI subscription run, or a separate Anthropic API call) — deliberately not the Claude Code session you are talking to.

Parse `$ARGUMENTS` and build the command from **separate arguments** (never splice the raw string into a shell line):
- first bare word not starting with `-` → base git ref, pass as `--base <ref>`
- `--staged` → review staged changes only
- nothing → uncommitted changes vs HEAD

Run exactly:

```
node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" review --provider claude [--base <ref>] [--staged]
```

Then present the review to the user **verbatim** — do not soften, summarize, or re-rank its findings. Preserve its severities and verdict. If the command errored (e.g. not configured or no changes), relay the error and point the user to `/llm-review:claude-code-setup`.
