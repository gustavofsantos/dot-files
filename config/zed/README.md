# Zed

A daily-driver port of the Neovim setup (`config/nvim`), built for reading code,
reviewing diffs, queuing `rvw` notes, and making small edits — paired with an
external terminal (tmux or Rex) running coding agents.

`link-xdg-config.sh` links this directory to `~/.config/zed`, so every file here
is live: Zed reloads `settings.json`, `keymap.json`, and `tasks.json` on save.

| File | Holds |
|---|---|
| `settings.json` | `options.lua`, completions, diagnostics, git/diff defaults, languages, extensions, and the theme |
| `keymap.json` | `keymaps.lua`, plugin keymaps, and Vim text objects (leader `space`, native `ctrl-a` preserved) |
| `tasks.json` | The `rvw` review queue bridge to agents in tmux/Rex |
| `themes/cursorized.json` | `colors/cursorized.lua` and the Ghostty cursorized palettes, light and dark |

## Pairing with tmux / Rex

- **Zed AI is disabled (`"disable_ai": true`)** — turns off the Agent Panel,
  Threads Sidebar, Edit Prediction, and Inline Assistant so Zed stays focused on
  reading and editing.
- **No tmux emulation in Zed** — `ctrl-a` is left to native Vim increment, and
  agents/lazygit/tests stay in your terminal.
- **Disk sync with agents** — `"close_on_file_delete": true` closes stale tabs
  when an agent deletes or renames files, and `"format_on_save": "off"` avoids
  reformatting files on small edits.
- **Open from terminal** — run `zed .` (or `zed -n .` for a new window) from any
  worktree or project in tmux/Rex.

## Neovim mapping (leader `space`)

| Neovim | Zed |
|---|---|
| Telescope `o` / `b` / `e` / `f` / `l` / `h` / `F3` | File finder, tab switcher (`ctrl-d` closes), file finder (recent first), buffer search, project search, command palette, project search for word/selection |
| oil `-` | Reveal in the project panel (`show_hidden` on); `-` or `ctrl-q` closes it |
| Navigator `ctrl-h/j/k/l`, `ctrl-\` | Move across editor splits, docks, and panels; jump to previous pane |
| `gr{a,d,r,i,n,t}`, `K`, `gf` | Code actions, definition, references, implementation, rename, type definition, hover, format |
| `gD` / `gK` / `]d` / `]e` | Current-file diagnostics (`DeployCurrentFile`), toggle inline diagnostics, next/prev diagnostic, next/prev error |
| gitsigns `]h` / `[h`, `dhp`, `ghr`, `ghdt` | Next/prev hunk, toggle hunk inline, restore hunk, project diff (`staged_hollow` gutter style) |
| diffview `dv` / `dvc`, visual `b` | Split project diff, close diff, git blame |
| `<leader><leader>`, `ws`/`wS`, `W`, `Q`, `yp` | Alternate file, splits, save all, quit, copy relative path (`path:line` in visual mode) |
| flash `s` / `S` | `vim::HelixJumpToWord` (word-start jump labels), `editor::SelectLargerSyntaxNode` |
| Native completion `C-Space` / `C-n` / `C-p` / `C-y` / `C-e` | Same keys in insert / completion menu |
| `:W`, `:Wq`, `:Qall`, … | `command_aliases` |
| Markdown `j`/`k`, soft wrap, Mermaid (`snacks.image`) | Display-line `j`/`k`, `soft_wrap: editor_width`, `space m p` opens built-in split Markdown preview (native Mermaid rendering) |
| Vale (`vale_ls`) | `vale` extension in `auto_install_extensions` |

Built-in Zed Vim mode also provides surround (`ys`/`cs`/`ds`), comments (`gc`),
Tree-sitter motions (`]m`/`[m`, `]]`/`[[`, `af`/`if`, `ac`/`ic`), and this
keymap enables syntax-aware quote/bracket text objects (`ciq`/`cib`/`csq`/`csb`
via `MiniQuotes` / `MiniBrackets`).

## Review queue (rvw)

`bin/zed-review` is the Zed side of `after/plugin/review.lua`. It runs as a task
and reads the selection from the task environment (`ZED_FILE`, `ZED_ROW`,
`ZED_SELECTED_TEXT`). The comment is typed in a Zed tab opened with
`zed --existing --wait`: save and close the tab to queue it, or close it empty
to cancel.

| Neovim | Zed |
|---|---|
| visual `<CR>` | Queue a comment on the selection (`space r a` also works in normal mode) |
| `<leader>re` | Edit the comment nearest the cursor |
| `<leader>rd` | Delete it (`rvw rm`) |
| `<leader>ro` | `path:line` list in the terminal; ctrl-click an entry to jump |
| `<leader>rx` | Clear every open review comment on this branch (`rvw clear`) |

Tests: `bats test_bin/zed-review.bats`.

## Remaining gaps vs Neovim

- **No review gutter signs.** Zed extensions cannot draw custom gutter signs, so
  queued comments are viewed via `space r o` (`<leader>rr` has nothing to redraw).
- **No per-language line-number toggle.** Markdown and Clojure keep relative line
  numbers (unlike `after/ftplugin/{markdown,clojure}.lua`); `:set nonu nornu`
  toggles them per buffer when needed.
