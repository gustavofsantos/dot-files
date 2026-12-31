---
paths:
  - "config/nvim/**"
---

## Neovim config

Entry point: `config/nvim/init.lua` → loads `config/options`, `config/keymaps`, `config/completion` (native insert completion), `config/autocmds`, `config/pack`.

Plugins are managed by Neovim's native `vim.pack` (0.12+), pinned in `config/nvim/nvim-pack-lock.json`. `config/pack.lua` installs and loads plugins at startup with one `vim.pack.add`. It then sources every file in `lua/plugins/` by path; these files are plain setup code, not specs. Build steps (`make`, `:TSUpdate`) run from a `PackChanged` autocmd. Leader is `<Space>`, local leader is `,`.
