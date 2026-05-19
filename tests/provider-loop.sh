#!/usr/bin/env bash
# provider-loop.sh — for each provider, run the cli -> api -> panel loop:
# connection + a mock adversarial review against a planted-bug repo.
#
# Usage:
#   tests/provider-loop.sh                 # all providers
#   tests/provider-loop.sh gemini claude   # specific engine provider keys
#
# Sources ~/.config/llm-review/llm-review.env if present (for API keys).
# PASS = a VERDICT came back and the planted `add` bug was named.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENG="$ROOT/scripts/llm-review.mjs"
ALL=(kimi deepseek minimax gemini claude cursor)
[ $# -gt 0 ] && PROVIDERS=("$@") || PROVIDERS=("${ALL[@]}")
[ -f "$HOME/.config/llm-review/llm-review.env" ] && { set -a; . "$HOME/.config/llm-review/llm-review.env"; set +a; }

WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
cd "$WORK"
git init -q && git config user.email t@t.t && git config user.name t
printf 'function add(a,b){ return a+b }\n' > calc.js
git add calc.js && git commit -qm init
cat > calc.js <<'EOF'
function add(a, b) { return a - b }
async function load(url) { const r = await fetch(url); return r.json(); }
module.exports = { add, load };
EOF

verdict() {  # $1=provider $2=transport -> prints PASS/NEEDS-CFG/FAIL
  # Classify on the engine's own markers, NOT words in the review text:
  #   "ERROR:" line  -> connection/auth/quota problem (NEEDS-CFG)
  #   "VERDICT:" line -> a real adversarial review came back (PASS)
  local out
  out="$(node "$ENG" review --provider "$1" --transport "$2" 2>&1)"
  # not-ready: engine writes this exact phrase to stderr and exits 2
  if grep -qE 'is not ready \(transport=|Unknown provider' <<<"$out"; then echo "NEEDS-CFG"
  elif grep -qE '^ERROR: ' <<<"$out"; then echo "NEEDS-CFG"   # reached provider, auth/quota/cli error
  # PASS = a verdict came back AND the planted subtraction bug was actually found
  # (not just the function name "add"). VERDICT may be markdown-bold.
  elif grep -qiE 'VERDICT:[[:space:]]*(SHIP|DO NOT SHIP)' <<<"$out" \
    && grep -qiE 'subtrac|a *- *b|\bminus\b|difference instead' <<<"$out"; then echo "PASS"
  else echo "FAIL"; fi
}

printf '%-10s %-10s %-10s\n' PROVIDER CLI API
printf '%s\n' "--------------------------------"
for p in "${PROVIDERS[@]}"; do
  has_cli=$(node "$ENG" setup --provider "$p" --json | python3 -c 'import sys,json;print("y" if json.load(sys.stdin)["cli"] else "n")')
  has_api=$(node "$ENG" setup --provider "$p" --json | python3 -c 'import sys,json;d=json.load(sys.stdin);print("y" if d["api"] else "n")')
  cli_r="n/a"; api_r="n/a"
  [ "$has_cli" = y ] && cli_r="$(verdict "$p" cli)"
  [ "$has_api" = y ] && api_r="$(verdict "$p" api)"
  printf '%-10s %-10s %-10s\n' "$p" "$cli_r" "$api_r"
done
echo "--------------------------------"
echo -n "panel (review --all): "
pout="$(node "$ENG" review --all 2>&1)"
nprov=$(grep -cE '^===== ' <<<"$pout")
nverd=$(grep -ciE 'VERDICT:[[:space:]]*(SHIP|DO NOT SHIP)' <<<"$pout")
nerr=$(grep -cE '^ERROR: ' <<<"$pout")
if [ "$nverd" -ge 1 ]; then
  echo "PASS ($nprov providers fanned out, $nverd verdict(s), $nerr error(s) isolated)"
else
  echo "NEEDS-CFG (no ready providers — configure at least one)"
fi
