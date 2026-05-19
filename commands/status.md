---
description: Live connection status — actually probes each LLM provider to show what works in this local setup right now.
allowed-tools: Bash(node:*)
---

Show the **live** connection status for every provider. Unlike `/llm-review:setup`
(which only checks whether a key/CLI is configured), this actually sends a tiny
probe to each provider and reports what genuinely works right now.

Run:

```
node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" status
```

Relay the full output to the user **verbatim** — it is a ready-to-read status
table (icons: ✅ working, ⚪ unconfigured, 🔑 bad key, 💳 no balance/quota,
🔒 CLI not logged in, ❌ error). Then point them at `/llm-review:<provider>-setup`
for any provider they want to fix. Note that `/llm-review:panel` will invoke
exactly the ✅ providers.
