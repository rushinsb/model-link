# shellcheck shell=bash
# Shared helpers for model-link: flat TOML config plus filesystem checks.

ml_default_config() {
  printf '%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}/model-link/config.toml"
}

ml_note() {
  printf '%s: %s\n' "${ML_PROG:-model-link}" "$*" >&2
}

ml_config_get() {
  ml_file=$1
  ml_key=$2
  [ -f "$ml_file" ] || return 1
  awk -v key="$ml_key" '
    /^[[:space:]]*#/ { next }
    {
      line = $0
      sub(/#.*$/, "", line)
      if (line ~ "^[[:space:]]*" key "[[:space:]]*=") {
        value = line
        sub("^[[:space:]]*" key "[[:space:]]*=[[:space:]]*", "", value)
        gsub(/^"|"$/, "", value)
        sub(/[[:space:]]+$/, "", value)
        print value
        exit
      }
    }
  ' "$ml_file"
}

ml_config_load() {
  ml_file=$1
  ML_CACHE_ROOT=${XDG_CACHE_HOME:-$HOME/.cache}/model-link
  ML_PREFIX=models
  ML_CONFIG_FILE=$ml_file
  [ -f "$ml_file" ] || return 0

  ml_value=$(ml_config_get "$ml_file" cache_root) || ml_value=
  if [ -n "$ml_value" ]; then
    ML_CACHE_ROOT=$ml_value
  fi
  ml_value=$(ml_config_get "$ml_file" prefix) || ml_value=
  if [ -n "$ml_value" ]; then
    ML_PREFIX=$ml_value
  fi
  return 0
}

ml_abs_dir() {
  (CDPATH= cd -- "$1" 2>/dev/null && pwd -P)
}

ml_check_name() {
  case $1 in
    ""|.|..) return 1 ;;
    */*) return 1 ;;
    -*|.*) return 1 ;;
  esac
  printf '%s' "$1" | grep -Eq '^[A-Za-z0-9][A-Za-z0-9._-]*$'
}

ml_check_source() {
  ml_src=$1
  if [ ! -d "$ml_src" ]; then
    ml_note "source is not a directory: $ml_src"
    return 1
  fi
  case $ml_src in
    "$ML_CACHE_ROOT"/*)
      ml_note "source lives inside the cache root: $ml_src"
      return 1
      ;;
  esac
  return 0
}

ml_check_target() {
  ml_target=$1
  ml_src=$2
  if [ -L "$ml_target" ]; then
    ml_current=$(readlink -- "$ml_target") || ml_current=
    if [ "$ml_current" = "$ml_src" ]; then
      return 3
    fi
    if [ "${ML_FORCE:-0}" -ne 1 ]; then
      ml_note "link points elsewhere: $ml_target -> $ml_current"
      ml_note "rerun with --force to replace it"
      return 4
    fi
    return 0
  fi
  if [ -e "$ml_target" ]; then
    ml_note "refusing to replace a real file or directory: $ml_target"
    return 4
  fi
  return 0
}
