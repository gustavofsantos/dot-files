---
paths:
  - "bin/git-*-worktree*"
  - "bin/project-dirs"
  - "bin/tmux-worktree"
  - "bin/tmux-sessionizer"
  - ".gitconfig"
  - "test_bin/git-worktree.bats"
  - "test_bin/project-dirs.bats"
  - "test_bin/tmux-worktree.bats"
---

## Projects and worktrees

`~/.projects` lists the repositories you care about: one directory per line, `~` expanded,
`#` comments, globs (`~/Workplace/*`) expanded. `create-local-files.sh` seeds it once.
`bin/project-dirs` prints each entry followed by that repo's linked worktrees, and
`tmux-sessionizer` (`prefix O`), Doom's `gs/sessionizer` and Zed's `project: open` all pick
from that list. `$PROJECTS_FILE` overrides the path.

Worktrees live in one place: `${WORKTREES_HOME:-~/.worktrees}/<project>/<branch>` (`/` in
the branch becomes `-`; `<project>` is the main tree's dir name). The sessionizer names
their sessions `<project>-<branch>`.

| Script | Alias | What it does |
|---|---|---|
| `git-add-worktree <branch> [<base>]` | `git wta` | Prints the worktree for `<branch>`, creating it if needed: reuses a worktree that already has it, else checks out the local branch, else tracks `origin/<branch>`, else creates it from `<base>` (default `HEAD`). Symlinks `.claude`, `.cursor`, `.agents`, `AGENTS.md`, `CLAUDE.local.md` from the main tree. Last output line is the path |
| `git-checkout-worktree` | `git wtc` | Same as `git-add-worktree` |
| `git-remove-worktree <branch>` | `git wtr` | Removes the worktree holding `<branch>` (keeps the branch) |
| `git-prune-worktrees` | `git wtp` | Offers to remove each linked worktree, flagging deleted branches |

GitMaster's own preferences are `gitmaster.*` keys in `.gitconfig` (a `[gitmaster …]` block near the top), tracked here and overridden per repository in `.git/config` the way git does it; the app writes UI changes to `~/.gitconfig`, which is this file through the symlink.

`gitmaster worktree` (the GitMaster CLI, `list`/`branches`/`path`/`add`/`include`) is the same
create-or-reuse logic and layout (`WORKTREES_HOME`) as `git-add-worktree`, plus a
`.worktreeinclude` file at the repo root that links ignored files such as `.env` into new
worktrees instead of copying them. It is reachable from git (`git wtl` lists paths, `git wtb`
branch and path) and from tmux through `tmux-worktree`:

| Script | Alias | What it does |
|---|---|---|
| `tmux-worktree [<branch>]` | tmux `prefix W` | fzf over every branch (local and remote-only); creates the worktree when the branch has none (a name that matches nothing starts a new branch from `HEAD`), then enters its session through `tmux-sessionizer` |
| `tmux-worktree --existing` | tmux `prefix T` | fzf over the repo's existing worktrees only; creates nothing |
| `tmux-worktree --all` | tmux `prefix G` (also `prefix P`) | fzf over `<project> <branch>` of every project `project-dirs` prints (the `~/.projects` list `tmux-sessionizer` reads): each repo's local branches plus `origin`'s that have no local one, read with `git for-each-ref` (refs only, no working tree or network) and streamed, so the picker opens at once however many and however large the repos are. Text that matches nothing, or Alt-Enter, starts a new branch: the last word is the branch, the words before it pre-filter a repo picker that skips itself on one match (`bil feat/x` → `feat/x` in `billing`). Combines with `--existing` |

`gitmaster worktree` also takes `--repo <path>` and, for `list`/`branches`, `--repos-from <file|->` (one folder per line). It never reads `~/.projects` itself: `project-dirs` pipes the list in. All need `gitmaster` on `PATH`. Tests: `bats test_bin/git-worktree.bats test_bin/project-dirs.bats test_bin/tmux-worktree.bats`.
