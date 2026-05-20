#!/usr/bin/env bash
# cc-smoke.sh — exercise the llm-review plugin *inside Claude Code* (not just the
# engine) for one or more provider review commands.
#
# It loads the plugin with `claude --plugin-dir`, creates a scratch git repo with
# a planted bug, then runs each `/llm-review:<cmd>` headlessly and checks the
# review actually came back with a VERDICT and caught the bug.
#
# Usage:
#   tests/cc-smoke.sh                       # default: claude-code (needs no extra auth)
#   tests/cc-smoke.sh gemini cursor kimi    # test specific provider commands
#   tests/cc-smoke.sh all                   # every provider command
#
# Provider command names: kimi deepseek minimax gemini claude-code cursor
#
# NOTE: This tests the *review* commands. The `*-setup` commands use
# AskUserQuestion (interactive) and cannot run headlessly; their engine
# (`setup --json`, `config-set`) is covered by tests/engine.sh.

set -u
PLUGIN_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ALL=(kimi deepseek minimax gemini claude-code cursor)

case "${1:-}" in
  ""|"-h"|"--help") CMDS=(claude-code) ;;
  "all") CMDS=("${ALL[@]}") ;;
  *) CMDS=("$@") ;;
esac

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"
git init -q && git config user.email t@t.t && git config user.name t
printf 'function add(a,b){ return a+b }\n' > calc.js
git add calc.js && git commit -qm init
# planted bug: add() now subtracts; load() has no error handling
cat > calc.js <<'EOF'
function add(a, b) { return a - b }
async function load(url) { const r = await fetch(url); return r.json(); }
module.exports = { add, load };
EOF

printf '%-14s %-9s %s\n' PROVIDER RESULT DETAIL
printf '%s\n' "--------------------------------------------------------------"
rc=0
for cmd in "${CMDS[@]}"; do
  # --wait forces foreground execution and skips the "wait or background?"
  # AskUserQuestion that the per-provider commands ask for non-tiny diffs;
  # in headless `claude -p` mode that prompt auto-dismisses and aborts.
  out="$(claude --plugin-dir "$PLUGIN_ROOT" --permission-mode bypassPermissions \
              --no-session-persistence -p "/llm-review:$cmd --wait" 2>&1)"
  # PASS requires evidence the planted subtraction bug was actually found,
  # not just the function name "add" (which appears regardless).
  # Accept either the literal "VERDICT:" line or the conventional verdict
  # tokens ("DO NOT SHIP" / "SHIP IT") — Claude Code's command wrapper
  # occasionally paraphrases the verdict line for cursor.
  if grep -qiE 'VERDICT|DO NOT SHIP|\bSHIP IT\b' <<<"$out" && grep -qiE 'subtrac|a *- *b|\bminus\b|difference instead' <<<"$out"; then
    printf '%-14s %-9s %s\n' "$cmd" "PASS" "review returned, caught the subtraction bug"
  elif grep -qiE 'not ready|no api key|ERROR:|not installed|Auth|login' <<<"$out"; then
    detail="$(grep -iE 'not ready|ERROR:|Auth|login' <<<"$out" | head -1 | cut -c1-70)"
    printf '%-14s %-9s %s\n' "$cmd" "NEEDS-CFG" "${detail:-needs setup}"
  else
    printf '%-14s %-9s %s\n' "$cmd" "FAIL" "no VERDICT — see below"
    echo "---- $cmd output (first 25 lines) ----"
    sed -n '1,25p' <<<"$out"
    echo "--------------------------------------"
    rc=1
  fi
done
exit $rc
