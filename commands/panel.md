---
description: Fan-out adversarial review — every working model (Claude, Cursor, DeepSeek, Gemini, Kimi, MiniMax) reviews your changes in parallel, then a consensus synthesis.
argument-hint: "[base-git-ref] [--staged]  (optional; defaults to uncommitted changes)"
allowed-tools: Bash(node:*)
---

Run an adversarial **review panel**: every configured provider reviews the same diff in parallel.

Parse `$ARGUMENTS` and build the command from **separate arguments** (never splice the raw string into a shell line):
- first bare word not starting with `-` → base git ref, pass as `--base <ref>`
- `--staged` → review staged changes only
- nothing → uncommitted changes vs HEAD

Run exactly:

```
node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" review --all [--base <ref>] [--staged]
```

The script first **pre-flights** every configured provider and only invokes the ones verified to work in this local setup. It prints a header like:

```
Panel pre-flight — 3/5 model(s) verified working in this setup.
Invoking: gemini (cli), claude (cli), deepseek (api)
Skipping: minimax — no balance / quota exceeded, kimi — CLI not logged in
```

then one section per invoked model, each delimited by a `===== <provider> · <label> · <model> =====` header. After it returns:

1. **Surface the pre-flight "Invoking / Skipping" lines first**, verbatim, so the user knows exactly which models ran and why others were skipped.
2. **Show each model's raw review verbatim**, under its own heading, in the order returned. Do not drop or soften any findings.
3. Then add a final **"## Panel synthesis"** section that you write, doing only aggregation (not your own new review):
   - **Consensus** — issues flagged by 2+ models (these are highest-confidence; list them first with which models agreed).
   - **Single-model findings** — notable issues only one model raised (lower confidence, but may be real blind-spot catches; keep them, attributed).
   - **Disagreements** — where models reached opposite conclusions or conflicting verdicts.
   - **Overall verdict** — combine the per-model verdicts: if any model says DO NOT SHIP, surface that prominently with its reason.
4. If a section still shows `ERROR:` (rare — passed pre-flight then failed), note which model and continue. If the pre-flight invoked nothing, point the user to `/llm-review:status`.

Be a neutral aggregator. Do not inject your own opinions into the synthesis beyond grouping and de-duplicating what the panel said.
