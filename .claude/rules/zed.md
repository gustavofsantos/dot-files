---
paths:
  - "config/zed/**"
  - "bin/zed-review"
---

## Zed config

`config/zed/` ports the Neovim setup (`config/nvim`) to Zed for reading code, reviewing diffs,
and small edits, paired with an external terminal (tmux or Rex) for coding agents:
`settings.json` (options, `disable_ai`, LSPs, extensions), `keymap.json` (nvim leader `space`
maps, `ctrl-h/j/k/l` pane navigation, no tmux prefix), `tasks.json` (`rvw` review queue tasks),
and `themes/cursorized.json` (the cursorized palette from `colors/cursorized.lua`).
`config/zed/README.md` maps each binding to its Neovim origin and lists remaining gaps.
