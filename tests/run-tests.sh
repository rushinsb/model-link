#!/usr/bin/env bash
# Runs every tests/case_*.sh script and reports a summary.
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
failures=0
ran=0

for case_file in "$ROOT_DIR"/tests/case_*.sh; do
  [ -f "$case_file" ] || continue
  ran=$((ran + 1))
  printf '== %s\n' "$(basename -- "$case_file")"
  if bash "$case_file"; then
    :
  else
    failures=$((failures + 1))
  fi
done

if [ "$ran" -eq 0 ]; then
  printf 'no case files found\n' >&2
  exit 1
fi

printf '%s case file(s), %s failure(s)\n' "$ran" "$failures"
[ "$failures" -eq 0 ]
