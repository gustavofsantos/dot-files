# Neovim Config

A small setup for reading code, navigating and occasional edits.

## Plugins

Managed by `vim.pack`, pinned in `nvim-pack-lock.json`. Neovim 0.13 ships the commands
(`:help vim.pack-commands`); this config adds none of its own.

| Task | Do |
| --- | --- |
| Add | add the repo to `vim.pack.add` in `lua/config/pack.lua`, then `:restart` |
| List installed, without downloading | `:packupdate ++offline` (`:quit` to close) |
| Update all, or one | `:packupdate` / `:packupdate name`; `:write` applies, `:quit` discards |
| Match the lockfile after a `git pull` | `:restart`, then `:packupdate ++lockfile` |
| Remove | delete it from `pack.lua`, `:restart`, `:packdel name` |
| Remove everything no longer in `pack.lua` | `:packdel ++all` |
| Diagnose | `:checkhealth vim.pack` |
