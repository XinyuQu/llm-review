---
description: Guided setup for DeepSeek reviews — DeepSeek has no CLI, so this configures an API key.
allowed-tools: Bash(node:*), AskUserQuestion
---

Guided setup for the **deepseek** provider. Follow this exactly; do not improvise extra steps.

**Step 1 — probe status:**

```
node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" setup --provider deepseek --json
```

Parse the JSON: `mode`, `api` (`hasKey`, `primaryEnv`, `keyHelp`), `ready`, `resolvedTransport`, `reviewCommand`. DeepSeek is `mode: api-only` (no official CLI) — API key only, no subscription option.

**Step 2 — if already `ready`:** tell the user it's set up, then `AskUserQuestion` once: `Keep current setup` vs `Reconfigure`. If keep → show status and stop.

**Step 3 — API KEY FLOW:**
1. Tell the user where to get a key: `api.keyHelp`.
2. Offer how to provide it, most secure first:
   - **Recommended:** run `/plugin`, open llm-review config, paste the key into the secure prompt (stored in the OS keychain).
   - Or export `api.primaryEnv` in their shell for this session.
   - Advanced — the **user** runs this in their own terminal (never you): `printf %s 'THE_KEY' | node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" config-set --provider deepseek --transport api --api-key-stdin` (key via stdin, never in argv; writes `~/.config/llm-review/config.json`, chmod 600).

   **Security — hard rule:** never run any command containing the literal key yourself; a crafted key can inject shell commands. If the user pasted a key into the chat, do NOT put it in a command — tell them it is now exposed, to add it via the keychain (`/plugin`) or their own shell env, and to rotate it.
3. Re-run the Step 1 probe and present it.

**Step 4 — finish:** state whether the provider is now ready and show the exact review command (`reviewCommand`, i.e. `/llm-review:deepseek`). Use `AskUserQuestion` at most once in this flow.
