#!/usr/bin/env bash
# Link, idempotency, conflict and prune behaviour for bin/model-link.
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BIN=$ROOT_DIR/bin/model-link
SANDBOX=$(mktemp -d)
trap 'rm -rf "$SANDBOX"' EXIT

export XDG_CACHE_HOME=$SANDBOX/cache
export XDG_CONFIG_HOME=$SANDBOX/config
LINKS=$XDG_CACHE_HOME/model-link/models

mkdir -p "$SANDBOX/models/llama-3-8b" "$SANDBOX/models/mistral-7b"
mkdir -p "$XDG_CONFIG_HOME/model-link"
printf 'cache_root = "%s"\nprefix = "models"\n' "$XDG_CACHE_HOME/model-link" \
  > "$XDG_CONFIG_HOME/model-link/config.toml"

failures=0

expect_status() {
  label=$1
  want=$2
  shift 2
  if "$@" >"$SANDBOX/out" 2>"$SANDBOX/err"; then
    got=0
  else
    got=$?
  fi
  if [ "$got" -eq "$want" ]; then
    printf 'ok   %s\n' "$label"
  else
    printf 'FAIL %s: wanted exit %s, got %s\n' "$label" "$want" "$got"
    sed 's/^/     /' "$SANDBOX/err"
    failures=$((failures + 1))
  fi
}

expect_status "link creates symlink" 0 "$BIN" "$SANDBOX/models/llama-3-8b" llama-3-8b
if [ -L "$LINKS/llama-3-8b" ]; then
  printf 'ok   symlink exists\n'
else
  printf 'FAIL symlink missing\n'
  failures=$((failures + 1))
fi

expect_status "second run is a no-op" 0 "$BIN" "$SANDBOX/models/llama-3-8b" llama-3-8b
if grep -q '^unchanged' "$SANDBOX/out"; then
  printf 'ok   reports unchanged\n'
else
  printf 'FAIL no unchanged notice\n'
  failures=$((failures + 1))
fi

expect_status "missing source exits 1" 1 "$BIN" "$SANDBOX/models/gone" gone
expect_status "path in name exits 2" 2 "$BIN" "$SANDBOX/models/llama-3-8b" ../escape

mkdir -p "$LINKS/manual"
expect_status "real directory exits 4" 4 "$BIN" "$SANDBOX/models/llama-3-8b" manual
expect_status "foreign link exits 4" 4 "$BIN" "$SANDBOX/models/mistral-7b" llama-3-8b
expect_status "force replaces link" 0 "$BIN" --force "$SANDBOX/models/mistral-7b" llama-3-8b

expect_status "list exits clean" 0 "$BIN" --list
if grep -q 'llama-3-8b' "$SANDBOX/out"; then
  printf 'ok   list mentions link\n'
else
  printf 'FAIL list output empty\n'
  failures=$((failures + 1))
fi

rm -rf "$SANDBOX/models/mistral-7b"
expect_status "prune drops broken link" 0 "$BIN" --prune
if [ -L "$LINKS/llama-3-8b" ]; then
  printf 'FAIL broken link kept\n'
  failures=$((failures + 1))
else
  printf 'ok   broken link removed\n'
fi

if [ "$failures" -ne 0 ]; then
  printf '%s failure(s)\n' "$failures"
  exit 1
fi
printf 'case_link: all checks passed\n'
