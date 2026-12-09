#!/usr/bin/env bash
# --dry-run must report planned work and leave the cache untouched.
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BIN=$ROOT_DIR/bin/model-link
SANDBOX=$(mktemp -d)
trap 'rm -rf "$SANDBOX"' EXIT

export XDG_CACHE_HOME=$SANDBOX/cache
export XDG_CONFIG_HOME=$SANDBOX/config
LINKS=$XDG_CACHE_HOME/model-link/models

mkdir -p "$SANDBOX/models/qwen-4b" "$XDG_CONFIG_HOME/model-link"
printf 'cache_root = "%s"\nprefix = "models"\n' "$XDG_CACHE_HOME/model-link" \
  > "$XDG_CONFIG_HOME/model-link/config.toml"

failures=0

output=$("$BIN" --dry-run "$SANDBOX/models/qwen-4b" qwen-4b)
if printf '%s' "$output" | grep -q '^would link'; then
  printf 'ok   dry-run reports the link\n'
else
  printf 'FAIL dry-run output: %s\n' "$output"
  failures=$((failures + 1))
fi

if [ -L "$LINKS/qwen-4b" ]; then
  printf 'FAIL dry-run created a link\n'
  failures=$((failures + 1))
else
  printf 'ok   dry-run left the cache alone\n'
fi

"$BIN" "$SANDBOX/models/qwen-4b" qwen-4b >/dev/null
rm -rf "$SANDBOX/models/qwen-4b"

prune_output=$("$BIN" --prune --dry-run)
if printf '%s' "$prune_output" | grep -q '^would remove'; then
  printf 'ok   prune honours dry-run\n'
else
  printf 'FAIL prune dry-run output: %s\n' "$prune_output"
  failures=$((failures + 1))
fi

if [ -L "$LINKS/qwen-4b" ]; then
  printf 'ok   link still present after dry prune\n'
else
  printf 'FAIL link vanished during dry prune\n'
  failures=$((failures + 1))
fi

if [ "$failures" -ne 0 ]; then
  printf '%s failure(s)\n' "$failures"
  exit 1
fi
printf 'case_dry_run: all checks passed\n'
