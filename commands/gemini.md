---
description: Adversarial code review of your current changes by Google Gemini.
argument-hint: "[base-git-ref] [--staged] [--reasoning] [--search] (optional; defaults to uncommitted changes)"
allowed-tools: Bash(node:*)
---

Get an adversarial code review from **Gemini** of the current changes.

Decide the diff scope and flags from the argument the user passed (`$ARGUMENTS`):
- If they passed a git ref, review against it: add `--base <ref>`.
- If they passed `--reasoning`, add `--reasoning` to the command.
- If they passed `--search`, add `--search` to the command.
- If they passed nothing, review uncommitted changes vs HEAD (no extra flags).

Run exactly:

```
node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" review --provider gemini [flags extracted from $ARGUMENTS]
```

Then present Gemini's review to the user **verbatim** — do not soften, summarize, or re-rank its findings. It is an independent second opinion; preserve its severities and verdict. If the command errored (e.g. missing API key or no changes), relay the error and point the user to `/llm-review:setup`.
