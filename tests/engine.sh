#!/usr/bin/env bash
# engine.sh — fast, offline checks of the llm-review engine (no model calls).
# Covers syntax, provider resolution, the setup probe JSON, and config-set.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENG="$ROOT/scripts/llm-review.mjs"
PROVIDERS=(kimi deepseek minimax gemini claude cursor)
fail=0
ok()   { printf '  ok   %s\n' "$1"; }
bad()  { printf '  FAIL %s\n' "$1"; fail=1; }

echo "1. syntax"
node --check "$ENG" && ok "node --check" || bad "node --check"

echo "2. setup --json for every provider (mode + shape)"
for p in "${PROVIDERS[@]}"; do
  json="$(node "$ENG" setup --provider "$p" --json 2>&1)" || { bad "$p setup errored"; continue; }
  mode="$(python3 -c "import sys,json;print(json.loads(sys.argv[1])['mode'])" "$json" 2>/dev/null)"
  case "$p:$mode" in
    cursor:cli-only|deepseek:api-only|minimax:api-only|kimi:both|gemini:both|claude:both)
      ok "$p mode=$mode" ;;
    *) bad "$p unexpected mode=$mode" ;;
  esac
done

echo "3. config-set round-trip (transport only, isolated HOME)"
TMPH="$(mktemp -d)"
HOME="$TMPH" node "$ENG" config-set --provider gemini --transport cli >/dev/null \
  && [ "$(HOME="$TMPH" node "$ENG" setup --provider gemini --json | python3 -c 'import sys,json;print(json.load(sys.stdin)["configuredTransport"])')" = "cli" ] \
  && ok "config-set persists transport" || bad "config-set round-trip"
[ "$(stat -f '%Lp' "$TMPH/.config/llm-review/config.json" 2>/dev/null || stat -c '%a' "$TMPH/.config/llm-review/config.json")" = "600" ] \
  && ok "config file chmod 600" || bad "config file not 600"
rm -rf "$TMPH"

echo "3b. project config trust gate (Option B / codex pattern)"
TMPH="$(mktemp -d)"; PROJ="$(mktemp -d)"
mkdir -p "$TMPH/.config/llm-review"
git init -q "$PROJ" && git -C "$PROJ" config user.email t@t.t && git -C "$PROJ" config user.name t
printf '{ "deepseek": { "transport": "api" } }\n' > "$PROJ/.llm-review.json"
gv() { (cd "$PROJ" && HOME="$TMPH" node "$ENG" setup --provider deepseek --json | python3 -c 'import sys,json;print(json.load(sys.stdin)["configuredTransport"])'); }
# untrusted (default): project config must be ignored
printf '{ "deepseek": { "transport": "cli" } }\n' > "$TMPH/.config/llm-review/config.json"
[ "$(gv)" = "cli" ] && ok "untrusted project config ignored" || bad "trust gate not enforced"
# trusted: project config honored
printf '{ "trustProjectConfig": true, "deepseek": { "transport": "cli" } }\n' > "$TMPH/.config/llm-review/config.json"
[ "$(gv)" = "api" ] && ok "trusted project config honored" || bad "trusted override failed"
# no project file -> user value
rm -f "$PROJ/.llm-review.json"
[ "$(gv)" = "cli" ] && ok "falls back to user without project file" || bad "user fallback"
rm -rf "$TMPH" "$PROJ"

echo "4. error paths"
node "$ENG" review --provider bogus 2>&1 | grep -qi 'unknown provider' && ok "unknown provider rejected" || bad "unknown provider"
node "$ENG" setup --provider bogus 2>&1 | grep -qi 'unknown provider' && ok "setup unknown rejected" || bad "setup unknown"

[ $fail -eq 0 ] && echo "ALL ENGINE CHECKS PASSED" || echo "ENGINE CHECKS FAILED"
exit $fail
