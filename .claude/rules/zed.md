---
paths:
  - "config/zed/**"
  - "bin/zed-review"
---

## Zed config

`config/zed/` ports the Neovim + tmux setup to Zed: `settings.json` (options), `keymap.json`
(nvim leader maps plus the tmux `ctrl-a` prefix), `tasks.json` (lazygit, tests, rvw), and
`themes/cursorized.json` (the cursorized palette from `colors/cursorized.lua`). Terminals and
agents live as center tabs so `ctrl-h/j/k/l` crosses code and agents as tmux did.
`config/zed/README.md` maps each binding to its origin and lists what Zed cannot reproduce.
