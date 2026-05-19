---
description: Guided setup for Claude reviews — choose API key or subscription (Claude Code CLI).
allowed-tools: Bash(node:*), Bash(npm:*), Bash(curl:*), Bash(bash:*), Bash(sh:*), Bash(brew:*), AskUserQuestion
---

Guided setup for the **claude** provider. Follow this exactly; do not improvise extra steps.

**Step 1 — probe status:**

```
node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" setup --provider claude --json
```

Parse the JSON: `mode`, `cli` (`command`, `installed`, `installCmd`, `login`), `api` (`hasKey`, `primaryEnv`, `keyHelp`), `ready`, `resolvedTransport`, `reviewCommand`.

**Step 2 — if already `ready`:** tell the user it's set up via `resolvedTransport`, then `AskUserQuestion` once: `Keep current setup` vs `Reconfigure`. If keep → show status and stop.

**Step 3 — choose a path by `mode`:**
- `api-only` → API KEY FLOW.
- `cli-only` → SUBSCRIPTION FLOW.
- `both` → `AskUserQuestion` exactly once: "How do you want to connect to Claude?" with options, first one suffixed `(Recommended)`:
  - `Subscription via the {cli.command} CLI (Recommended)` — reuses your existing Claude Code login, usually cheaper for heavy use
  - `API key` — pay-per-token Anthropic API

**SUBSCRIPTION FLOW:**
1. If `cli.installed` is false and `cli.installCmd` is set: `AskUserQuestion` once — `Install {cli.command} now (Recommended)` vs `Skip for now`. If install, run `cli.installCmd` via Bash, then re-run the Step 1 probe. If skip, present status and stop.
2. Persist the choice: `node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" config-set --provider claude --transport cli`
3. Re-run the Step 1 probe. If `cli.login` indicates a login is still required (it is not the "already authenticated" note), tell the user to authenticate **themselves** in this session by typing: `!{cli.login}` — this is an interactive login you cannot perform for them. (For Claude this is normally already authenticated because Claude Code is running.)
4. Present the final probe output.

**API KEY FLOW:**
1. Tell the user where to get a key: `api.keyHelp`.
2. Offer how to provide it, most secure first:
   - **Recommended:** run `/plugin`, open llm-review config, paste the key into the secure prompt (stored in the OS keychain).
   - Or export `api.primaryEnv` in their shell for this session.
   - Advanced — the **user** runs this in their own terminal (never you): `printf %s 'THE_KEY' | node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" config-set --provider claude --transport api --api-key-stdin` (key via stdin, never in argv; writes `~/.config/llm-review/config.json`, chmod 600).

   **Security — hard rule:** never run any command containing the literal key yourself; a crafted key can inject shell commands. If the user pasted a key into the chat, do NOT put it in a command — tell them it is now exposed, to add it via the keychain (`/plugin`) or their own shell env, and to rotate it.
3. Re-run the Step 1 probe and present it.

**Step 4 — finish:** state whether the provider is now ready and show the exact review command (`reviewCommand`, i.e. `/llm-review:claude-code`). Use `AskUserQuestion` at most twice total in this whole flow.
