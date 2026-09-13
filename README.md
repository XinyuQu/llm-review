

# llm-review — multi-model AI code review for Claude Code & Codex

**Get a second (or sixth) AI opinion on your code, before you ship.**

`llm-review` is an open-source plugin for AI coding tools (Claude Code and
Codex today) that runs your git diff past six *other* LLMs — **Claude, Cursor,
DeepSeek, Gemini 3.5 Flash, Kimi, and MiniMax** — for independent, adversarial
code review. Run one model for a quick second opinion, or the whole **panel**
at once for a multi-model consensus verdict before merge.

Built for developers who want a rival model (or six) to pressure-test their
code without leaving the AI coding workflow they already have — and without
paying flagship-only prices. Several of the supported providers (Gemini
Flash, DeepSeek, Kimi, MiniMax) are meaningfully cheaper per token than
flagship reviewers, so fanning a diff out across the panel is an affordable
way to broaden coverage. See the [cost FAQ](#what-does-it-cost-to-run-a-panel-code-review)
for published rate cards.

> **Status:** 1.0.0 ships as a **Claude Code** and **Codex** plugin (same repo,
> two manifests). More host tools and more model providers are on the
> [roadmap](#roadmap). Last updated 2026-05-19.

This extends the idea behind OpenAI's
[`codex-plugin-cc`](https://github.com/openai/codex-plugin-cc)
(`/codex:adversarial-review`) to many model providers — including ones that
have no CLI of their own.

## Why use multiple LLMs to review code?

A model that reviews its own work shares its own blind spots and sycophancy
bias. A *different* vendor's model has non-overlapping biases, so it catches
things the author's model misses. More reviewers, more bugs caught.

- **Higher recall, fewer false negatives.** Bugs spotted by ≥2 models in the
  panel are high-confidence findings; bugs flagged by only one are still
  worth a look. Consensus, not single-model opinion.
- **Affordable second opinions.** Open-ecosystem providers (Kimi, DeepSeek,
  MiniMax) and Gemini Flash bill at a fraction of flagship per-token rates
  like Claude Opus, so fanning a diff out across the panel is an affordable
  way to broaden coverage rather than a luxury.
- **Use what you already pay for.** If you have a Claude, Cursor, Gemini, or
  Kimi subscription, `llm-review` shells out to its official CLI and reuses
  your existing login — no per-token billing for that provider.
- **Open-source-friendly providers.** DeepSeek, Kimi, and MiniMax bring
  strong coding benchmarks at a fraction of US-flagship pricing, so the
  panel isn't just six tonal variations of GPT.

## What you get

- `/llm-review:panel` — every working model reviews your changes in parallel, then a consensus synthesis
- `/llm-review:claude-code`, `:cursor`, `:deepseek`, `:gemini`, `:kimi`, `:minimax` — a single model's adversarial review
- `/llm-review:<provider>-setup` — guided per-provider setup (API key **or** subscription)
- `/llm-review:status` — live connection status: what actually works right now
- `/llm-review:setup` — overview of every provider and transport
- `/llm-review:jobs` — list / inspect background reviews (long reviews can run detached and persist across sessions)

Every review ends with a severity-tagged finding list and a **SHIP / SHIP WITH
FIXES / DO NOT SHIP** verdict. No praise, no summaries — just what's wrong.

## Requirements

- A plugin-capable **AI coding tool** — **Claude Code** and **Codex** today; others on the [roadmap](#roadmap)
- **Node.js 18+** (uses built-in `fetch`; no `npm install`, zero dependencies)
- **git**
- For each provider you want: **either** an API key **or** its official CLI
  installed and logged in (a subscription/login is usually far cheaper than
  per-token API for heavy review use)

## Install

### Claude Code

Add the marketplace, install, reload, then run setup:

```bash
/plugin marketplace add XinyuQu/llm-review
/plugin install llm-review@llm-review
/reload-plugins
/llm-review:setup
```

Or run from a local clone without a marketplace:

```bash
git clone https://github.com/XinyuQu/llm-review
claude --plugin-dir ./llm-review
```

### Codex

Codex shares the marketplace manifest with Claude Code; only the
per-plugin manifest differs (`.codex-plugin/plugin.json` vs
`.claude-plugin/plugin.json`). Install from GitHub:

```bash
codex plugin marketplace add XinyuQu/llm-review
```

Or from a local clone:

```bash
codex plugin marketplace add /path/to/llm-review
```

Then enable the plugin (in `~/.codex/config.toml`):

```toml
[plugins."llm-review@llm-review"]
enabled = true
```

In an interactive Codex session, ask: *"use the llm-review skill to run a
panel review of my changes"*. The skill routes intent → engine subcommands.

## Setup

Configure only the providers you want, one at a time. Each guided command probes
status, asks whether you want an **API key** or a **subscription (CLI)**,
auto-installs the CLI if missing, and points you at the login step:

```bash
/llm-review:claude-code-setup
/llm-review:cursor-setup
/llm-review:deepseek-setup
/llm-review:gemini-setup
/llm-review:kimi-setup
/llm-review:minimax-setup
```

API keys can be supplied three ways (the engine reads them in this order):

1. Plugin secure prompts → `CLAUDE_PLUGIN_OPTION_*` (OS keychain — most secure)
2. Environment variables: `MOONSHOT_API_KEY`/`KIMI_API_KEY`, `DEEPSEEK_API_KEY`,
   `MINIMAX_API_KEY`, `GEMINI_API_KEY`/`GOOGLE_API_KEY`, `ANTHROPIC_API_KEY`
3. `~/.config/llm-review/config.json` (written by the setup flow, chmod 600)

Get keys: [Kimi](https://platform.moonshot.ai) ·
[DeepSeek](https://platform.deepseek.com) ·
[MiniMax](https://platform.minimax.io) ·
[Gemini](https://aistudio.google.com/apikey) ·
[Anthropic](https://console.anthropic.com)

Run `/llm-review:status` any time to see what genuinely works.

## Usage

```bash
/llm-review:panel              # all working models review uncommitted changes
/llm-review:panel main         # review this branch vs the merge-base of main
/llm-review:kimi origin/main   # just Kimi, branch vs origin/main
/llm-review:gemini             # just Gemini, uncommitted changes
```

| Command | What it does |
| --- | --- |
| `/llm-review:panel` | Pre-flights every provider, invokes only the ones verified working, fans out parallel reviews, then a consensus synthesis (highest-confidence = flagged by 2+ models) |
| `/llm-review:claude-code` … `:minimax` | One model's adversarial review |
| `/llm-review:status` | Live per-provider connection status |
| `/llm-review:setup` | Provider/transport overview |
| `/llm-review:<provider>-setup` | Guided per-provider setup |

All review commands take an optional base git ref (default: uncommitted changes
vs `HEAD`).

## Transports & pricing

Every provider has a `transport`: `api`, `cli`, or `auto` (default).

- **`api`** — direct HTTP call, needs an API key, billed pay-per-token.
- **`cli`** — shells out to the provider's official CLI, reusing its
  subscription/login. No API key; a flat subscription is often *far* cheaper for
  heavy use. Available for `claude`, `cursor`, `gemini`, `kimi`.
- **`auto`** — use the CLI if its binary is on `PATH`, else the API.

Set per provider via `~/.config/llm-review/config.json` (`"transport": "cli"`) or
`LLM_REVIEW_<NAME>_TRANSPORT`. (`cursor` is CLI-only — no public chat API;
`deepseek`/`minimax` are API-only — no official CLI.)

## Configuration

Defaults are each provider's **flagship** model. Resolution precedence, highest
first (mirrors codex-plugin-cc's user + project layering):

1. Env var `LLM_REVIEW_<NAME>_MODEL` / `LLM_REVIEW_<NAME>_TRANSPORT`
2. **Project** config: `.llm-review.json` in the directory you run the review in
3. **User** config: `~/.config/llm-review/config.json`
4. Built-in flagship default

Project config requires explicit trust (mirrors codex-plugin-cc) — set
`"trustProjectConfig": true` in your user config first, then a project's
`.llm-review.json` can override the safe keys `transport` and `model`:

```json
// .llm-review.json (project root)
{ "gemini": { "model": "gemini-3.5-flash" }, "deepseek": { "transport": "api" } }
```

| Provider | Default model | Transport | Cost tier | Notes |
| --- | --- | --- | --- | --- |
| claude | `claude-opus-4-7` | api / cli | $$$$ | Premium reviewer; strong on architecture-heavy diffs. CLI uses your Claude Code default model. |
| cursor | `composer-2.5` | cli only | subscription | Editor-tuned reviewer. Pinned via `--model`; no public chat API. |
| deepseek | `deepseek-v4-pro` | api only | $ | Strong open-ecosystem reasoner at a fraction of US-flagship pricing. |
| gemini | `gemini-3.5-flash` | api / cli | $ | Fast + long context + strong cost/quality ratio. CLI is `agy` (Antigravity CLI; consumer `gemini-cli` sunset 2026-06-18). |
| kimi | `kimi-k2.6` | api / cli | $ | Long-context coding model from Moonshot, very aggressive pricing. |
| minimax | `MiniMax-M2.7` | api only | $ | Cheap, fast Chinese-vendor reviewer for casual second opinions. |

## How it works

Each command shells out to a single zero-dependency Node script
(`scripts/llm-review.mjs`) that computes the git diff and sends it to the chosen
provider(s) with a strict adversarial-reviewer system prompt. `panel` first
**pre-flights** every provider with a tiny probe and only invokes the ones that
actually work in your setup — printing an `Invoking: … / Skipping: …` line so you
know exactly which models ran. Your AI coding tool (the host agent — Claude Code,
Codex, etc.) then aggregates the results into a consensus / single-model /
disagreement synthesis.

## Security

API keys are never committed and never printed. Store them outside the repo —
the plugin reads from the OS keychain, environment, or
`~/.config/llm-review/config.json` (chmod 600). Nothing secret lives in the
project tree; `.gitignore` blocks `.env*`, key files, and local config.

## Testing

```bash
tests/engine.sh                 # fast, offline: syntax, provider resolution, config-set
tests/cc-smoke.sh all           # loads the plugin in real Claude Code, runs the slash commands
tests/codex-smoke.sh deepseek   # same shape, but for the Codex surface (via `codex exec`)
tests/provider-loop.sh          # per provider: cli -> api -> panel (connection + mock review)
```

`cc-smoke.sh` and `codex-smoke.sh` are the real end-to-end checks: they
load the plugin with `claude --plugin-dir` / `codex plugin marketplace add`,
create a scratch repo with a planted bug, invoke the actual review command,
and assert a verdict came back and caught the bug.

## Known limitations

- **Large diffs + slow CLI providers.** Reviewing very large diffs can
  exceed a CLI provider's timeout (kimi/cursor agents are slow). Scope the
  review with a base ref (e.g. `/llm-review:panel main`) or prefer API
  transport for big changes. The panel reports such a provider as `ERROR`
  and continues with the rest.
- **Pre-flight probe** checks reachability/auth/quota, not answer quality,
  so a provider can pass pre-flight then still fail the full review.
- **Prompt injection.** The diff is untrusted; the system prompt instructs
  models to ignore in-diff instructions, but a determined payload may still
  influence a model. Treat a single model's verdict as advisory; the panel
  consensus is more robust.

## Roadmap

### What's next

**More model providers** (the immediate focus):

- [ ] Grok (xAI)
- [ ] Meta Muse Spark
- [ ] Qwen (Alibaba)
- [ ] Xiaomi MiMo
- [ ] Zai (Z.ai)

**More host tools** — Cursor's plugin surface, Aider, and others. (Claude
Code and Codex ship in 1.0.0.)

### Later

Non-adversarial `/review`, a Stop-hook review gate (like codex-plugin-cc),
evidence/confidence scoring, OpenRouter passthrough, PID-liveness check for
orphaned background jobs.

Issues and PRs welcome.

## Frequently asked questions

### How is `llm-review` different from `codex-plugin-cc`'s `/codex:adversarial-review`?

`codex-plugin-cc` ships a single command that asks Codex/GPT to adversarially
review your diff. `llm-review` generalises the same idea to six providers
(Claude, Cursor, DeepSeek, Gemini, Kimi, MiniMax), adds a `panel` mode that
runs them in parallel for a consensus verdict, and supports both API keys and
provider CLIs as transports. Same review prompt shape, much wider model
coverage.

### What does it cost to run a panel code review?

It depends which models you include. Published API rate cards as of
May 2026, per 1M tokens:

| Model | Input | Output |
| --- | --- | --- |
| Kimi K2.6 (Moonshot) | $0.95 | $4.00 |
| Gemini 3.5 Flash | $1.50 | $9.00 |
| Claude Opus 4.7 | $5.00 | $25.00 |

Claude Opus is roughly **3–6× the per-token cost** of Gemini Flash or Kimi,
so a panel that includes Opus is dominated by Opus pricing, while a panel
of the cheaper providers (Gemini Flash + Kimi + DeepSeek + MiniMax) stays
in budget-model territory. If you already have a Claude Code, Cursor,
Gemini, or Kimi subscription, set that provider's transport to `cli` and
it costs nothing extra on top. See [Transports & pricing](#transports--pricing).

Sources: [Anthropic API pricing](https://www.anthropic.com/pricing),
[Google Gemini API pricing](https://ai.google.dev/gemini-api/docs/pricing),
[Moonshot Kimi API pricing](https://platform.moonshot.ai).

### Do I need an API key for every model?

No. Configure only the providers you want. The `panel` command pre-flights
each one and skips any that aren't set up, so you can start with one or two
and add more later. Cursor is CLI-only; DeepSeek and MiniMax are API-only;
the rest support either path.

### Is my code sent to the model providers?

Yes — `llm-review` always sends the git diff of your changes to whichever
providers you've enabled. **CLI-transport reviewers** (Claude, Cursor, Kimi,
Gemini via their local agents) additionally read the rest of the repo by
default, so they can open related files — definitions, callers, config, tests —
to judge a change in context; whatever they read can be sent to that provider.
**API-transport reviewers** (DeepSeek, MiniMax, and any provider you run via
API key) only ever see the diff, since an HTTP call can't read your filesystem.

A note on "read-only": the reviewers are *instructed* to only read, and run in
their non-interactive headless modes. Only **Cursor** is launched with a flag
that hard-enforces it (`--mode ask`); for Claude, Kimi, and Gemini the read-only
property relies on the CLI's headless default not granting write/exec tools, not
on a sandbox this plugin imposes. Treat the explore default as "trusted local
agents reading your repo," not as OS-enforced confinement.

Pass `--diff-only` for minimal exposure: every reviewer then sees only the
diff, and CLI reviewers are launched from an empty throwaway git repo (not your
repo) so a well-behaved CLI has nothing local to read. This is a best-effort
boundary that relies on the CLI honoring its working directory, not OS-level
sandboxing. If your code can't leave your machine, also only
configure providers whose data policies you're comfortable with, or use CLI
transports that ride on subscriptions you already trust.

### What's the cheapest way to run AI code reviews?

Use the CLI transport for any provider you already subscribe to (Claude
Code, Cursor, Gemini, Kimi) — review calls then ride on your existing
subscription and cost nothing extra per token. For pure pay-per-token API
use, the open-ecosystem providers (Kimi, DeepSeek, MiniMax) and Gemini
Flash are the cheapest panellists; Claude Opus is the expensive one. See
the [cost FAQ](#what-does-it-cost-to-run-a-panel-code-review) above for
published rate cards.

### Why review with Gemini 3.5 Flash specifically?

Gemini 3.5 Flash launched on 2026-05-19 at Google I/O — Google's newest,
fast, 1M-token-context tier. It outperforms Claude Opus 4.7 on agentic
benchmarks like **MCP Atlas (83.6%)** and **Terminal-Bench 2.1 (76.2%)**,
while costing $1.50 / $9 per 1M input/output tokens — roughly a third of
Opus's $5 / $25. Opus still wins **SWE-Bench Pro** (repo-scale code
edits), so in a mixed panel Flash is a strong fast wide-net reviewer and
Opus stays useful for diffs that need deeper repository reasoning.

Sources: [Gemini 3.5 launch (Google)](https://blog.google/innovation-and-ai/models-and-research/gemini-models/gemini-3-5/),
[Gemini 3.5 Flash model card (DeepMind)](https://deepmind.google/models/model-cards/gemini-3-5-flash/).

### Does it work with Cursor / Aider / other AI coding tools?

Claude Code and Codex ship as supported hosts in 1.0.0 (same repo, two
manifests). Cursor, Aider, and other host tools are on the
[roadmap](#roadmap). The core engine is a single zero-dependency Node script,
so wiring it into any host that can invoke a CLI is straightforward.

### Is `llm-review` open source?

Yes — Apache-2.0 licensed. The whole engine is a single Node script
(`scripts/llm-review.mjs`) with no `npm install` step and no runtime
dependencies, so you can read every line that touches your code or your
keys before installing.

## License

Apache-2.0 — see [LICENSE](./LICENSE).
