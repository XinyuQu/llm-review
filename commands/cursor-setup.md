---
description: Guided setup for Cursor reviews — Cursor is CLI-only; auto-install cursor-agent and guide login.
allowed-tools: Bash(node:*), Bash(npm:*), Bash(curl:*), Bash(bash:*), Bash(sh:*), Bash(brew:*), AskUserQuestion
---

Guided setup for the **cursor** provider. Follow this exactly; do not improvise extra steps.

**Step 1 — probe status:**

```
node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" setup --provider cursor --json
```

Parse the JSON: `mode`, `cli` (`command`, `installed`, `installCmd`, `login`), `api` (`hasKey`, `primaryEnv`, `keyHelp`), `ready`, `resolvedTransport`, `reviewCommand`. Cursor is `mode: cli-only` (no public chat API) — there is no API-key option.

**Step 2 — if already `ready`:** tell the user it's set up via `resolvedTransport`, then `AskUserQuestion` once: `Keep current setup` vs `Reconfigure`. If keep → show status and stop.

**Step 3 — path:** `mode` is `cli-only`, so go straight to the SUBSCRIPTION FLOW (do not ask API vs subscription).

**SUBSCRIPTION FLOW:**
1. If `cli.installed` is false and `cli.installCmd` is set: `AskUserQuestion` once — `Install {cli.command} now (Recommended)` vs `Skip for now`. If install, run `cli.installCmd` via Bash, then re-run the Step 1 probe. If skip, present status and stop.
2. Persist the choice: `node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" config-set --provider cursor --transport cli`
3. Re-run the Step 1 probe. Cursor requires login: tell the user to authenticate **themselves** in this session by typing: `!{cli.login}` (i.e. `!cursor-agent login`) — this is an interactive login you cannot perform for them. They can alternatively set `CURSOR_API_KEY` in their environment.
4. Present the final probe output.

**Step 4 — finish:** state whether the provider is now ready and show the exact review command (`reviewCommand`, i.e. `/llm-review:cursor`). Use `AskUserQuestion` at most twice total in this whole flow.
