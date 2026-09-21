# model-link

Link model directories into one stable cache path, with checks before anything is replaced.

## Quick start

```sh
git clone https://github.com/rushinsb/model-link
cd model-link
./bin/model-link ~/models/llama-3-8b llama-3-8b
```

```
linked /srv/models/cache/models/llama-3-8b -> /mnt/models/llama-3-8b
```

Point the runtime at `~/.cache/model-link/models`; the path stays put when the
checkpoints move around on disk.

## Commands

| Command | Result |
| --- | --- |
| `model-link <source> <name>` | link source to `<cache_root>/<prefix>/<name>` |
| `model-link --list` | print managed links, broken ones marked |
| `model-link --prune` | remove links whose source directory is gone |

## Flags

| Flag | Default | Notes |
| --- | --- | --- |
| `--config <path>` | `$XDG_CONFIG_HOME/model-link/config.toml` | flat TOML file |
| `--dry-run` | off | print planned actions, touch nothing |
| `--force` | off | replace a symlink that points elsewhere |
| `-h`, `--help` | | usage text |

## Config

```toml
cache_root = "/srv/models/cache"
prefix = "models"
```

A missing file, or a missing key, falls back to `$XDG_CACHE_HOME/model-link`
and `models`.

## Exit codes

| Code | Meaning |
| --- | --- |
| 0 | linked, unchanged, or listing finished |
| 1 | source missing or not a directory |
| 2 | usage error, invalid link name |
| 4 | target exists as a file, directory, or foreign link |

## Tests

```sh
./tests/run-tests.sh
```

Each case runs inside a `mktemp -d` sandbox with its own `XDG_CACHE_HOME`;
nothing outside the sandbox is written.
