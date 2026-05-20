---
name: llm-review
description: "Adversarial code review from multiple LLM providers (Claude, Cursor, DeepSeek, Gemini, Kimi, MiniMax). Use when the user asks for a second opinion, a code review from another model, an adversarial review, a multi-model or panel review, a sanity check on a diff, or mentions @llm-review or any provider name in a review context."
---

# LLM Review

Use this skill when the user mentions `@llm-review`, asks for a second-opinion or adversarial code review, requests a multi-model / panel review, or names one of these providers in a review context: **Claude, Cursor, DeepSeek, Gemini, Kimi, MiniMax**.

The skill is a thin forwarder. It does **not** perform the review itself — it shells out to the plugin's Node engine and returns the model's verdict verbatim. Never paraphrase the verdict; show the engine output to the user.

## What the engine can do

The engine lives at `<plugin root>/scripts/llm-review.mjs`. It is zero-dependency Node (>=18). It has six subcommands:

| Subcommand | Purpose |
|---|---|
| `status` | Live connection probe for every configured provider (anti-echo arithmetic challenge). |
| `setup --provider <name>` | Returns JSON: `mode`, CLI install state, API key presence, `ready`, `resolvedTransport`, `reviewCommand`. |
| `config-set --provider <name> --transport <api\|cli> [--api-key-stdin]` | Persist per-provider transport/model. Keys via stdin only. |
| `review --provider <name> [--base <ref>] [--staged] [--background]` | Single-provider adversarial review. Add `--background` to detach; the call returns immediately with a job id. |
| `review --all [--base <ref>] [--staged] [--background]` | Panel review — pre-flights every configured provider, runs the verified-working ones in parallel (concurrency 3). |
| `jobs [<job-id>] [--all]` | List background reviews for this repo, or print one job's captured output. Job ids must match `^\d{8}-\d{6}-[a-z0-9]+-[a-z0-9]{4}$`. |

Providers: `claude`, `cursor`, `deepseek`, `gemini`, `kimi`, `minimax`. Each has a `transport`: `api` (key, pay-per-token) or `cli` (shell out to the provider's own CLI, reuse subscription).

## Routing user intent to a subcommand

| User says... | Run |
|---|---|
| "panel review", "review with all models", "adversarial review" (no provider named) | `node <plugin root>/scripts/llm-review.mjs review --all` |
| "have Claude review this", "ask Gemini to review", "kimi review my staged changes" | `node <plugin root>/scripts/llm-review.mjs review --provider <name>` |
| "what providers are working", "are my llm-review connections live", "check llm-review status" | `node <plugin root>/scripts/llm-review.mjs status` |
| "set up Gemini for llm-review", "configure DeepSeek" | First `node <plugin root>/scripts/llm-review.mjs setup --provider <name> --json`, then follow the JSON-driven flow below. |

**Default scope:** uncommitted changes vs HEAD. Honor explicit overrides: `--staged` for staged-only, `--base <ref>` for a diff against a base ref (e.g. `--base main`).

## Working directory rules

`review` reads `git diff` from the **current working directory**. Before invoking, verify the user is inside a git repo with non-empty changes:

```
git rev-parse --show-toplevel && git diff --stat HEAD
```

If the diff is empty and no `--staged` / `--base` was passed, tell the user there is nothing to review and stop — don't invoke the engine.

## Output handling

The engine prints the model's review report to stdout. Show it to the user verbatim, framed with the provider name. For a panel run, the engine separates per-provider sections itself — pass them through.

Every review ends with a line like `VERDICT: <approve|request changes|block>`. Highlight that line at the end of your response.

## Setup flow (when a provider isn't ready)

1. **Probe:** `node <plugin root>/scripts/llm-review.mjs setup --provider <name> --json`. Parse `mode` (`api-only` | `cli-only` | `both`), `cli.installed`, `cli.installCmd`, `cli.login`, `api.hasKey`, `api.primaryEnv`, `api.keyHelp`, `ready`, `resolvedTransport`, `reviewCommand`.
2. **If `ready`:** tell the user it's already set up via `resolvedTransport` and stop.
3. **If `mode` is `both`:** ask which transport (subscription via CLI is usually cheaper for heavy use; API key is pay-per-token).
4. **Subscription path:** if `cli.installed` is false, offer to run `cli.installCmd`. Then persist with `config-set --provider <name> --transport cli`. If `cli.login` indicates an interactive login is still required, tell the user to run it themselves in their own terminal: `<cli.login>` — you cannot perform an interactive browser login on their behalf.
5. **API key path:** tell the user where to get a key (`api.keyHelp`). Offer, in order: (a) export `api.primaryEnv` in their shell, (b) the **user** runs `printf %s 'THE_KEY' | node <plugin root>/scripts/llm-review.mjs config-set --provider <name> --transport api --api-key-stdin` in their own terminal.
6. **Re-probe** after any change and present the final status.

## Security — hard rule

**Never construct or run a shell command that contains a literal API key.** A crafted key can inject shell commands (`$(...)`, backticks, `;`, newlines). If the user pastes a key into chat:

1. Tell them the key is now exposed in the session transcript — they should rotate it.
2. Direct them to add it via their shell env (`export <provider>_API_KEY=...`) or via `config-set --api-key-stdin` **in their own terminal**.
3. Do not echo the key back. Do not put the key in any command you run.

The engine's `config-set --api-key-stdin` reads the key from fd 0 and writes it to `~/.config/llm-review/config.json` with mode `0600`. The key never appears in argv.

## Provider-specific notes (lifted from live testing)

- **Claude (CLI):** uses the user's existing Claude Code login. Default model `claude-opus-4-7`.
- **Cursor:** CLI-only — no chat API. CLI needs `--trust` in headless mode (the engine sets this); `--mode ask` keeps the run read-only. Default model `composer-2.5` (pinned via `--model`).
- **DeepSeek:** API-only — no official CLI. Reasoning model returns content in `reasoning_content`; engine handles this. Default model `deepseek-v4-pro`.
- **Gemini:** Both. API default is `gemini-3.5-flash` (Google's current flagship per the 2026-05-19 announcement; override via `LLM_REVIEW_GEMINI_MODEL` or config). CLI path is `agy` (Antigravity CLI; the successor to gemini-cli — consumer gemini-cli stops serving 2026-06-18). agy follows its own default model, so the engine does not pass `--model`.
- **Kimi:** Both. CLI needs `--quiet` (engine handles this) to avoid echoing the prompt back with ANSI escapes.
- **MiniMax:** API-only. A `sk-cp-` (coding plan) key works; an `sk-api-` key without balance will fail with a billing error — surface that error to the user.

## Codex sandbox notes

`codex exec --full-auto` runs in `workspace-write`, which **blocks outbound network and filesystem outside the workspace**. That blocks every llm-review path — API calls (need network) and CLI providers (need ports / log files in `~/`). In an interactive `codex` session, codex prompts for per-tool approval and reviews work fine. For non-interactive scripts that need to actually call the engine, pass `--dangerously-bypass-approvals-and-sandbox` (the user must explicitly opt in).

## Things the skill should NOT do

- Do not modify the user's working tree based on the review verdict. The review is advisory; let the user decide what to apply.
- Do not retry on a clean auth/quota error. Surface it. The right next step is `status` or `setup`, not retry.
- Do not stitch together a "consensus" yourself — the per-provider verdicts are the deliverable. The user reads disagreements.
- Do not call `review --all` as a first move if the user named a specific provider; respect the explicit choice.
