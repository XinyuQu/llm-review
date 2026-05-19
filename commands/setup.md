---
description: Overview of which review providers/transports are ready, and how to configure each.
allowed-tools: Bash(node:*)
---

Run the provider status check and relay its full output to the user verbatim (it is a ready-to-read status report — do not summarize or paraphrase it):

```
node "${CLAUDE_PLUGIN_ROOT}/scripts/llm-review.mjs" doctor
```

After showing the output, tell the user that to configure a specific provider they should run its **guided setup command**, which walks them through choosing an API key vs a subscription (CLI) and auto-installs the CLI if needed:

- `/llm-review:claude-code-setup`
- `/llm-review:cursor-setup`
- `/llm-review:deepseek-setup`
- `/llm-review:gemini-setup`
- `/llm-review:kimi-setup`
- `/llm-review:minimax-setup`

They only need to configure the providers they actually want to use.
