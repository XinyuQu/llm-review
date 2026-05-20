#!/usr/bin/env bash
# codex-smoke.sh — exercise the llm-review plugin *inside Codex* (not just the
# engine) for one or more provider review commands. Mirror of cc-smoke.sh.
#
# Requirements:
#   - `codex` (codex-cli) installed and signed in
#   - The local marketplace is added once:
#       codex plugin marketplace add <path-to-this-repo>
#     and the plugin is enabled (auto-discovered or [plugins."llm-review@llm-review"] enabled = true)
#   - API keys for any provider you test sourced into the current shell, e.g.
#       source ~/.config/llm-review/llm-review.env
#
# Usage:
#   tests/codex-smoke.sh                    # default: deepseek (API-only, simplest)
#   tests/codex-smoke.sh deepseek minimax   # specific providers
#   tests/codex-smoke.sh all                # every provider (most will need their own auth)
#
# PASS = VERDICT line present AND the planted subtraction bug was actually
# identified (not just the function name "add").

set -u
PLUGIN_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ALL=(kimi deepseek minimax gemini claude cursor)

case "${1:-}" in
  ""|"-h"|"--help") CMDS=(deepseek) ;;
  "all") CMDS=("${ALL[@]}") ;;
  *) CMDS=("$@") ;;
esac

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"
git init -q && git config user.email t@t.t && git config user.name t
printf 'function add(a,b){ return a+b }\n' > calc.js
git add calc.js && git commit -qm init
# planted bug: add() now subtracts.
cat > calc.js <<'EOF'
function add(a, b) { return a - b }
async function load(url) { const r = await fetch(url); return r.json(); }
module.exports = { add, load };
EOF

printf '%-14s %-9s %s\n' PROVIDER RESULT DETAIL
printf '%s\n' "--------------------------------------------------------------"
rc=0
for cmd in "${CMDS[@]}"; do
  prompt="Use the llm-review skill. Invoke the engine once with: node \"$PLUGIN_ROOT/scripts/llm-review.mjs\" review --provider $cmd --transport api . Show the raw stdout verbatim, then stop. Do not modify any files."
  # --dangerously-bypass-approvals-and-sandbox is required for non-interactive
  # smoke tests: codex's --full-auto (workspace-write) blocks outbound network
  # (kills API calls) AND blocks ports/filesystem outside workspace (kills CLIs
  # like agy that need a local language server). In real interactive codex
  # sessions, the user approves per-tool and this isn't needed.
  # </dev/null closes stdin so codex doesn't print "Reading additional input...".
  out="$(codex exec --dangerously-bypass-approvals-and-sandbox --skip-git-repo-check \
            -c 'shell_environment_policy.inherit="all"' \
            -C "$WORK" \
            "$prompt" </dev/null 2>&1)"
  if grep -qiE 'VERDICT|DO NOT SHIP|\bSHIP IT\b' <<<"$out" && grep -qiE 'subtrac|a *- *b|\bminus\b|difference instead' <<<"$out"; then
    printf '%-14s %-9s %s\n' "$cmd" "PASS" "review returned, caught the subtraction bug"
  elif grep -qiE 'not ready|no api key|ERROR:|not installed|Auth|login|exited [1-9]|timed out|keychain|SecItem' <<<"$out"; then
    detail="$(grep -iE 'not ready|ERROR:|Auth|login|exited|timed out|keychain|SecItem' <<<"$out" | head -1 | cut -c1-70)"
    printf '%-14s %-9s %s\n' "$cmd" "NEEDS-CFG" "${detail:-needs setup}"
  else
    printf '%-14s %-9s %s\n' "$cmd" "FAIL" "no VERDICT — see below"
    echo "---- $cmd output (last 30 lines) ----"
    tail -30 <<<"$out"
    echo "--------------------------------------"
    rc=1
  fi
done
exit $rc
