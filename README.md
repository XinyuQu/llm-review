# llm-review

**Get more LLMs to review your code.**

`llm-review` is a plugin for AI coding tools (Claude Code, Codex, and others)
that sends your changes to *other* AI models — Claude, Cursor, DeepSeek, Gemini, Kimi,
and MiniMax — for an independent, adversarial code review. Run one model
for a quick second opinion, or the whole **panel** at once for a multi-model
consensus before you ship.

It's for developers who want a rival model (or six) to pressure-test their code
without leaving the AI coding workflow they already have.

> **Status:** ships today as a **Claude Code** plugin. Support for more host
> tools (Codex, etc.) and more model providers is on the [roadmap](#roadmap).

> **Why other models?** A model reviewing its own work shares its own blind spots
> and sycophancy bias. A *different* vendor's model has non-overlapping biases, so
> it catches things the author's model misses. More reviewers, more bugs caught.

This extends the idea behind OpenAI's
[`codex-plugin-cc`](https://github.com/openai/codex-plugin-cc)
(`/codex:adversarial-review`) to many model providers — including ones that have
no CLI of their own.

## What you get

- `/llm-review:panel` — every working model reviews your changes in parallel, then a consensus synthesis
- `/llm-review:claude-code`, `:cursor`, `:deepseek`, `:gemini`, `:kimi`, `:minimax` — a single model's adversarial review
- `/llm-review:<provider>-setup` — guided per-provider setup (API key **or** subscription)
- `/llm-review:status` — live connection status: what actually works right now
- `/llm-review:setup` — overview of every provider and transport

Every review ends with a severity-tagged finding list and a **SHIP / SHIP WITH
FIXES / DO NOT SHIP** verdict. No praise, no summaries — just what's wrong.

## Requirements

- A plugin-capable **AI coding tool** — **Claude Code** today; Codex and others on the [roadmap](#roadmap)
- **Node.js 18+** (uses built-in `fetch`; no `npm install`, zero dependencies)
- **git**
- For each provider you want: **either** an API key **or** its official CLI
  installed and logged in (a subscription/login is usually far cheaper than
  per-token API for heavy review use)

## Install

In Claude Code, add the marketplace:

```bash
/plugin marketplace add XinyuQu/llm-review
```

Install the plugin:

```bash
/plugin install llm-review@llm-review
```

Reload plugins:

```bash
/reload-plugins
```

Then check status and configure a provider:

```bash
/llm-review:setup
```

Prefer to run from a local clone without a marketplace:

```bash
git clone https://github.com/XinyuQu/llm-review
claude --plugin-dir ./llm-review
```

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

```json
// .llm-review.json (project root)
{ "gemini": { "model": "gemini-2.5-flash" }, "deepseek": { "transport": "api" } }
```

| Provider | Default model | Notes |
| --- | --- | --- |
| claude | `claude-opus-4-7` | API path; CLI uses your Claude Code default |
| cursor | `composer-2.5` | CLI-only; pinned via `--model` |
| deepseek | `deepseek-v4-pro` | API only |
| gemini | `gemini-2.5-pro` | API path; CLI uses its own default |
| kimi | `kimi-k2.6` | API path; CLI uses its own default |
| minimax | `MiniMax-M2.7` | API only |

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
tests/provider-loop.sh          # per provider: cli -> api -> panel (connection + mock review)
```

`cc-smoke.sh` is the real end-to-end check: it loads the plugin with
`claude --plugin-dir`, creates a scratch repo with a planted bug, invokes the
actual `/llm-review:<provider>` slash command headlessly, and asserts a verdict
came back and caught the bug.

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

v0.1 is intentionally minimal: adversarial review + setup.

### What's next

**More model providers** (the immediate focus):

- [ ] Grok (xAI)
- [ ] Meta Muse Spark
- [ ] Qwen (Alibaba)
- [ ] Xiaomi MiMo
- [ ] Zai (Z.ai)

**More host tools** — run the same review panel from Codex and other AI coding
tools, not only Claude Code.

### Later

Non-adversarial `/review`, background/delegate jobs, a Stop-hook review gate
(like codex-plugin-cc), evidence/confidence scoring, OpenRouter passthrough.

Issues and PRs welcome.

## License

Apache-2.0 — see [LICENSE](./LICENSE).
