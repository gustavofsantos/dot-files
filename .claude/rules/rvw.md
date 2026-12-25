---
paths:
  - "bin/rvw"
  - "bin/zed-review"
  - "config/nvim/after/plugin/review.lua"
  - "config/doom/review.el"
  - "test_bin/rvw.bats"
  - "test_bin/review-nvim.bats"
  - "test_bin/zed-review.bats"
---

## Review queue (`rvw`)

`bin/rvw` holds code review comments written where you read the code, for the agent next
door to pick up. You select a region in the editor and type a comment. The agent runs
`rvw pull` and resolves each comment with a note.

Storage is SQLite at `<git-common-dir>/rvw.db` (`git rev-parse --git-common-dir`), so all
worktrees of a repository share one store. A comment belongs to the branch it was written
on, and commands see only the current branch unless given `--all`. Paths are stored
relative to the repository root. A comment goes `open` → `pulled` → `done`.

| Command | What it does |
|---|---|
| `rvw add --file F --lines N[-M] --comment TEXT` | Store a comment with a snapshot of the lines, read from disk or from `--code-file -` (the editor pipes the whole buffer, so unsaved edits count) |
| `rvw list` | Comments not yet done (`--file`, `--status active\|open\|pulled\|done\|all`, `--format text\|json\|markdown`). The editors draw their signs from `--format json --file` |
| `rvw pull` | Print the open comments as Markdown (or `--format json`) and mark them pulled, so none is handed over twice |
| `rvw resolve ID… [--note]` | Mark done, with what was done |
| `rvw show` / `edit` / `rm` / `clear` | Act on one comment by id; `clear` deletes the open ones |

The editors keep no copy of the comments: they shell out to `rvw` (or `$RVW_CMD`) for every
read and act by id.

- Neovim: `config/nvim/after/plugin/review.lua`. Visual `<CR>` adds (it also works on the
  right side of `:DiffviewOpen`, which is the real file), `<leader>r` prefix for
  `o` list, `e` edit, `d` delete, `x` clear, `r` refresh. Signs are redrawn on
  `BufEnter`/`BufWritePost`/`FocusGained`. Tests: `bats test_bin/review-nvim.bats`.
- Doom Emacs: `config/doom/review.el`, same model, marks in the fringe, `SPC r` prefix.
- Zed: `bin/zed-review`, run as tasks from `config/zed/tasks.json`. No signs (Zed has no
  gutter API). Tests: `bats test_bin/zed-review.bats`.

`rvw` tests: `bats test_bin/rvw.bats`. `~/go/bin` comes before `~/.bin` on `PATH`, so an
old Go `rvw` installed there shadows this one.
