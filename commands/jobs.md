---
description: List or inspect background llm-review jobs for this repo.
argument-hint: "[job-id] [--all]  (no arg lists recent jobs; <id> shows that review's output)"
allowed-tools: Bash(node:*)
---

Show background `/llm-review:*` jobs for this repo. Reviews launched in the
background persist as files under `.claude/llm-review-jobs/`, so you can pick
up their output later (even from a fresh Claude Code session).

Parse `$ARGUMENTS` and build the engine command from **separate** arguments
(never splice the raw string into a shell line — a crafted job id could
otherwise inject shell metacharacters):

- a bare word matching `^\d{8}-\d{6}-[a-z0-9]+-[a-z0-9]{4}$` → that job id,
  passed to the engine as a positional argument
- `--all` → pass through to the engine (show all jobs, not just recent)
- anything else → reject; tell the user the expected format and stop

Then run, passing the parsed arguments as separate arguments (one per array
element if invoking via JSON tool input, or each quoted separately in bash):

```
node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" jobs [<id>] [--all]
```

Relay the output **verbatim**.

- No argument → a compact table of recent jobs (active first, then completed),
  with id, status, provider, elapsed, started. Tell the user they can run
  `/llm-review:jobs <id>` to see a specific review's full output.
- `<id>` argument → that job's full captured review text, verbatim. If the job
  is still `running`, the partial output so far is shown — the user can re-run
  the command later to see more. If the job `failed`, the error is shown.
