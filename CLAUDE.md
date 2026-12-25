# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

Personal dotfiles. Everything is symlinked into `$HOME` by explicit scripts — no Stow. Running `./setup.sh` is the only install step.

## Setup

```bash
make install        # or ./setup.sh: links all files, merges Claude settings and Codex hooks
make help           # every target; each one runs a script in scripts/
make test           # all bats tests
bats test_bin/      # only the bin/ script tests
```

Re-running `setup.sh` is idempotent. `.claude/settings.json` is merged into
`~/.claude/settings.json`, not linked. Files under `.cursor/` are kept here but not installed.

## Local overrides (never committed)

- `~/.gitconfig.local` — git `[user] email` and any machine-specific git config
- `~/.zshlocal` — sourced at the end of `.zshrc`; machine-specific env vars, aliases, secrets
- `~/.fishlocal` — the same for fish, sourced at the end of `config/fish/config.fish` (fish syntax)

## Skills and agents

Skills and subagents live in the separate skills repo (`~/Projects/skills`, the `gs` plugin),
not here.

## Engineering vault

Every script that touches the knowledge-base vault resolves
`${ENGINEERING_HOME:-$HOME/engineering}`. Nothing hardcodes the path.

## More guidance

`.claude/rules/*.md` holds the notes for each area (hooks and agent checks, worktrees, `rvw`,
`pele`, mods, fish, Neovim, tmux, Zed). Claude Code loads each one when working with the files
in its `paths`; with another tool, read the matching file first.
