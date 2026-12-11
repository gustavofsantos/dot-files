# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

Personal dotfiles. Everything is symlinked into `$HOME` by explicit scripts — no Stow. Running `./setup.sh` is the only install step.

## Setup

```bash
make install        # or ./setup.sh: links all files, installs skills, merges Claude settings and Codex hooks
make agents         # only the agent part (scripts/install-agents.sh)
make help           # every target
```

`setup.sh` and the `Makefile` delegate to the same seven scripts in `scripts/` (one make target each):

| Script | What it does |
|--------|--------------|
| `link-home-files.sh` | Symlinks dotfiles (`.zshrc`, `.gitconfig`, etc.) into `$HOME` |
| `create-local-files.sh` | Touches `~/.gitconfig.local`, `~/.zshlocal` and `~/.fishlocal` if missing |
| `init-engineering-repo.sh` | Idempotently `git init`s `~/engineering`, writes its `.gitignore`, seeds the first commit |
| `link-bin-files.sh` | Symlinks every file in `bin/` into `~/.bin/` (hook scripts live there too, prefixed `hooks-*`) |
| `link-xdg-config.sh` | Symlinks each subdir of `config/` into `~/.config/` |
| `install-agents.sh` | Symlinks each `.agents/skills/<name>/` into `~/.agents/skills/` and from there into `~/.claude/skills/`, links each `.claude/agents/*.md` into `~/.claude/agents/` and `.cursor/agents/*.md` into `~/.cursor/agents/`, links each `.claude/mods/<name>/` into `~/.claude/mods/`, prunes links whose source is gone, merges `.codex/hooks.json` into `$CODEX_HOME/hooks.json`, and merges `.claude/settings.json` into `~/.claude/settings.json` |
| `set-caps-lock-ctrl.sh` | Sets the GNOME "Caps Lock as Ctrl" `xkb-options` key (`ctrl:nocaps`) via `gsettings`, no `gnome-tweaks` package needed. No-ops if `gsettings` is absent. |

Re-running `setup.sh` is idempotent (`ln -sf`).

## Local overrides (never committed)

- `~/.gitconfig.local` — git `[user] email` and any machine-specific git config
- `~/.zshlocal` — sourced at the end of `.zshrc`; machine-specific env vars, aliases, secrets
- `~/.fishlocal` — the same for fish, sourced at the end of `config/fish/config.fish` (fish syntax)

## Directory layout

- `bin/` — personal scripts added to `$PATH` via `~/.bin/`, including hook scripts (`hooks-*`)
- `.agents/skills/` — every skill, one directory each, installed by `install-agents.sh`. This is the source of truth; nothing under `~/.agents/skills/` or `~/.claude/skills/` that links here is hand-edited
- **Shared vs. per-harness.** `.agents/` holds only what every harness reads: skills. What
  only Claude Code reads lives under `.claude/`, what only Cursor reads under `.cursor/`.
  The same agent may exist in both, each with its own harness's frontmatter; duplication is
  accepted over a build step. Edit both copies when changing an agent's body.
- `.claude/agents/`, `.cursor/agents/` — subagent definitions, one `.md` each, linked into
  `~/.claude/agents/` and `~/.cursor/agents/` by `install-agents.sh`. `worker` serves
  `orchestrate`; `maintainability-reviewer` is a read-only reviewer; `desloper` strips slop
  from the branch diff and `pre-mortem` hunts for production-breaking failures in a change, both
  in a clean context (they replaced the `deslop` and `pre-mortem` skills). Claude copies use Claude keys
  (`model: haiku`, `tools`, `skills`); Cursor copies use Cursor keys (`model: composer-2.5`,
  `readonly`)
- `.claude/mods/` — Claude Code mods (function-hook plugins), one directory each, linked into `~/.claude/mods/` by `install-agents.sh` and loaded through `CLAUDE_CODE_PLUGIN_DIRS` (see "Mods")
- `.cursor/rules/`, `.cursor/hooks.json` — Cursor-only rules and hooks, kept here but not installed
- `test_bin/` — bats tests for `bin/` scripts, one `<script>.bats` per script
- `config/` — XDG config dirs: `nvim/`, `doom/`, `ghostty/`, `bat/`, `lazygit/`, `mise/`, `zed/`, `wezterm/`, `tmux/`, `fish/`, `sheldon/`, `starship.toml`, `vale/`
- `.claude/settings.json` — hand-maintained Claude Code settings (`permissions`/`env` (incl. `CLAUDE_CODE_PLUGIN_DIRS`)/`statusLine`/`theme`/`defaultMode`/`teammateMode`), merged into the global `~/.claude/settings.json` on install
- `.codex/` — `hooks.json`, merged into Codex's global hooks file on install

## Shell: fish (migrating from zsh)

`config/fish/` mirrors the zsh files and is linked to `~/.config/fish` by `link-xdg-config.sh`:

| zsh | fish |
|---|---|
| `.zshenv` | `conf.d/env.fish`: env vars and PATH (`fish_add_path --path`, so nothing goes to universal variables) |
| `.zshrc` | `config.fish`: brew, mise (`activate`, shims when non-interactive), zoxide, starship, `but` completions, vi keys, aliases/abbreviations, `~/.fishlocal` |
| `.zshrc` functions/aliases | `functions/` (autoloaded): `GO`, `gogh`, `testf` (runs `~/.zhelpers` through zsh), `sdk` (SDKMAN through bash, keeps its PATH/`*_HOME`), `posix_source` (loads a POSIX `export` file such as `~/.local_envs`), `fish_user_key_bindings` (fzf, Ctrl-D never exits) |

Plain shorthands are abbreviations; aliases that shadow a command (`ls`, `vim`, `emacs`, `em`) stay
aliases. zsh-autosuggestions, syntax highlighting, the completion menu and AUTOCD are fish built-ins.
`fish_variables` is gitignored. vim-test's `custom_testf` calls `zsh -c` so it works from either shell.

## Skills

Skills live flat under `.agents/skills/<skill>/` — a `SKILL.md` plus optional `references/`,
`scripts/`, and `assets/`. `install-agents.sh` links each one into `~/.agents/skills/<skill>`
and links that into `~/.claude/skills/<skill>`. Cursor reads `~/.claude/skills/` too, so one
directory serves both harnesses. The links are live: editing a `SKILL.md` here applies in
the next session with no install step. Re-run `setup.sh` only to add or remove a skill.

`~/.claude/skills/` also holds real directories that are not in this repo — the private
`domain-*` skills written by `domain-skill-creator`. Only symlinks there belong to this repo.

There is no separate rules mechanism. Focused steering and workflow profiles are skills.
The `rules-of-*` and `way-of-*` families stay model-invocable on purpose, so their
descriptions must name a narrow, focused effect. `critical-review` and
`rules-of-legacy-code` are manual profiles with `disable-model-invocation: true`. Scenario
skills can activate when a request matches their narrow boundary. Review, end-gate, and
batch skills (such as `reflect`) remain explicit when automatic use could take over another
task.

Conventions skills follow (keep them when editing):
- **Trigger is deliberate.** Automatically selected skills have a narrow scenario boundary.
  Manual profiles and explicit review or mutation gates set
  `disable-model-invocation: true`. Their descriptions explain the focused effect to the
  human who selects them and do not contain eager triggers.
- **Steps in `SKILL.md`, bulk reference behind pointers.** Branch-specific or
  phase-specific material lives in `references/*.md`, loaded only when that path runs
  (e.g. `reflect` loads `references/backlog.md` only for the backlog scope).
- **No dead pointers.** A skill may only reference skills, scripts, and agents that
  exist in this repo.
- **Scripts by installed path.** A skill runs its own script as
  `"$HOME/.agents/skills/<name>/scripts/<script>"`, the path `install-agents.sh` links,
  since skill scripts are not on `PATH`.
- **Skill scripts test in place.** A script under `.agents/skills/<name>/scripts/` keeps its
  bats tests beside it as `<script>_test.bats`, so the skill directory stays
  self-contained. `test_bin/` is only for `bin/` scripts.
- **Harness-agnostic bodies.** Claude Code and Cursor read the same `SKILL.md`. Don't name
  a specific subagent (say "use a subagent to explore X") or a Claude-only tool. Cursor's
  documented frontmatter is `name`/`description`/`paths`/`disable-model-invocation`/`metadata`;
  avoid Claude-only keys (`allowed-tools`, `context: fork`, …) on a skill that must work in
  Cursor, since it is unverified whether Cursor tolerates them.

Both test locations run under `bats`, and neither is discovered by `listchangedtests`,
which matches only `py|js|ts|clj`:

```bash
make test                                                   # both locations
bats test_bin/                                              # all bin/ script tests
bats .agents/skills/project/scripts/new_test.bats          # one skill script
```

### Reflect state

`reflect` in backlog scope reads Claude (`~/.claude/projects/*/*.jsonl`) and Cursor
(`~/.cursor/projects/*/agent-transcripts/*/*.jsonl`) transcripts. It tracks what it has
analyzed as a set in `${XDG_STATE_HOME:-~/.local/state}/reflect/analyzed.tsv`
(`harness<TAB>session-id<TAB>lines`). Pending means "on disk and not in the set, or grown
since it was recorded". The file is machine-local state, never committed; `sessions.sh seed`
marks everything on disk as analyzed.

## Mods

A mod is a Claude Code plugin of function hooks: `.claude-plugin/plugin.json`,
`hooks/hooks.json` naming one module, and `hooks/register.tsx` exporting `register(on, options)`.
Mods live under `.claude/mods/<name>/`. `install-agents.sh` links each one into
`~/.claude/mods/<name>`, and the `env.CLAUDE_CODE_PLUGIN_DIRS` entry in `.claude/settings.json`
lists those links (`:`-separated). Add a new mod's link there too. Claude Code watches these
folders, so an edit here reloads in a running interactive session. Keep a mod's tests beside it
under `tests/*.test.tsx`. Check a mod with `claude plugin validate <dir>` and `claude plugin test <dir>`.
The engine writes `.claude-plugin/types/` into a loaded mod, with its own `.gitignore`.

| Mod | What it does |
|---|---|
| `mermaid-render` | Draws ` ```mermaid ` blocks in Claude's replies as images inline in the terminal (kitty graphics protocol), rendered once by `mmdc` (mise `npm:@mermaid-js/mermaid-cli`) into `~/.cache/claude-mermaid/`. `source`/`expand` buttons under each diagram. `/mermaid` reopens the expanded pane. Options are in its `README.md` |

## Projections (`projection` skill)

`.agents/skills/projection/` is a take on GitHub Next's
[Projections](https://github.com/githubnext/projections): review a change by its structure
instead of its lines. `scripts/projection` is a single-file `uv run --script` (`uv` is in mise)
with pinned `tree-sitter` and `tree-sitter-language-pack` (grammars bundled), installed into
uv's cache on first run. It extracts an aspect of a revision into JSON, compares two
extractions by entity id, gives each change a verdict (`breaking`/`additive`/`behavior`/
`compatible`) and a reading order, and renders the result.

- `projection review [RANGE] [--open]` is the main entry. It compares every applicable aspect
  and writes one self-contained HTML page (`assets/viewer.html`) with Cytoscape + dagre
  embedded from `assets/vendor/` (MIT, copied unmodified from npm). The page offers zoom,
  pan, click-through to callers and callees, a context-depth control, and a per-definition
  code diff. The default range is the default branch's merge-base against the working tree.
- Built-in aspects: `clj-calls` (vars, defmethods and calls, aliases resolved),
  `clj-public-api`, `clj-namespaces`, `rust-public-api`, `rust-modules`.
- A repository adds its own aspects as executables at `.projections/<aspect>/extract`, usually
  built on `projection query <lang> <q.scm>`. The contract is in the skill's
  `references/aspects.md`.
- `extract`, `compare`, `render` (Mermaid/Markdown) and `view` (HTML from saved JSON) are the
  building blocks.

Tests: `bats .agents/skills/projection/scripts/projection_test.bats` (needs network once).

## Mermaid rendering (`pele`)

`bin/pele` is a single-file Bun shim over [Pele](https://github.com/obsidianmd/pele) that
renders Mermaid to SVG or PNG, built for pipes and agents: `pele flow.mmd -o flow.png --width 1600`,
or `… | pele -f png > out.png` (a ```` ```mermaid ```` fence around the input is stripped).
Pele is pinned in its import and installed by Bun's auto-install on first run, which only
works while no `package.json`/`node_modules` sits above `bin/`. `@resvg/resvg-js` is not: it is
installed once into `${XDG_CACHE_HOME:-~/.cache}/pele/resvg-<version>/` on the first PNG. On macOS
its loader probes the nonexistent `@resvg/resvg-js-darwin-universal`, and under auto-install that
probe became a registry 404 on every run (an `error: GET …` line after the PNG was written).

- Pele themes with `var(--pele-*)`, which only browsers resolve. By default `pele` resolves
  them (and `color-mix`) so the SVG stands alone and resvg can draw it; `--keep-vars` keeps them.
- PNG size: `--width`, `--height` (fit inside the box), else `--scale` (default 2).
  `--theme light|dark`, `--var accent=#f00`, `--background`, `--font`/`--font-file` shape the look.
- For agents: `--check` validates only, `--json` prints a result or `{ok:false,error:{code,line,column,snippet,message}}`.
  Exit 0 ok, 1 the diagram failed, 2 bad usage or I/O.
- Tests: `bats test_bin/pele.bats` (needs network once, to install the dependencies).
- Neovim: `snacks.image` hardcodes the command `mmdc` and only lets config change its arguments.
  `config/nvim/shims/mmdc` translates `-i -o -b -t -s` into a `pele` call, and
  `snacks.config.lua` prepends `shims/` to Neovim's `PATH` only, so the real `mmdc` (and the
  `mermaid-render` mod) are unaffected. Tests: `bats test_bin/nvim-mmdc-shim.bats`.

## Hooks

Hook scripts live under `bin/`, prefixed `hooks-*` (e.g. `hooks-vale-lint`) — the prefix
marks a script as hook-wired rather than a general personal command. The harness is passed
as an argument, not baked into the name. Each hook validates the harnesses it supports and
parses that harness's native stdin and response contract directly, with no shared envelope.
`bin/hooks-session-log` additionally takes `--event <name>`, since a harness's payload
doesn't self-identify its event.

Only Codex has hooks wired today. `.codex/hooks.json` wires `hooks-vale-lint --harness codex`
to `PostToolUse` for `apply_patch`/`Edit`/`Write`; `install-agents.sh` merges it into
`$CODEX_HOME/hooks.json` (normally `~/.codex/hooks.json`), replacing only its own prior
entry. The script extracts every Markdown path from Codex's apply-patch payload and returns
Vale feedback through `hookSpecificOutput.additionalContext`.

Claude Code and Cursor have no hook wiring in this repo since the `gustavofsantos` plugin
was removed (`5e55372`). `.claude/settings.json` carries no `hooks` key, and
`install-agents.sh` leaves any `hooks` key already in the global `~/.claude/settings.json`
untouched. Wiring a hook for Claude means adding it to `.claude/settings.json` (or the
global file); for Cursor, to `~/.cursor/hooks.json`.

Every other hook script is dormant: `hooks-notify`, `hooks-gitbutler-stop`,
`hooks-gitbutler-git`, `hooks-session-track`, `hooks-session-log`,
`hooks-engineering-autocommit`, `hooks-checks-snapshot`, `hooks-change-point-gate`, and
`claude-decision-gate`. Several already accept real `--harness cursor` input
(`hooks-session-track`, `hooks-session-log`, `hooks-engineering-autocommit`,
`hooks-checks-snapshot`). Cursor's native `stop` payload (`{status, loop_count}`) carries
no session or cwd correlation, so Cursor turn-end hooks are best-effort once wired.

`link-bin-files.sh` symlinks every file in `bin/` into `~/.bin/`, so a hook is reachable by
bare name. `tap-hook <hook> [args...]` wraps any hook command with debug logging; it names
its log file from the first argument (the hook), so it composes with `--harness`/`--event`.

`hooks-compare` is the default pattern for new hooks that relate two lifecycle events.
The first event runs `hooks-compare capture`; the second runs `hooks-compare release`,
optionally followed by `--files` or `--diff`, `--`, and a validation command. It
snapshots the complete Git worktree at capture time, reports only the intervening changes
at release time, and runs the validation only then. This keeps turn-time edits free of
repeated lint and test feedback while still returning failures to the agent at the
boundary. Harness dispatch comes from an `AGENT=claude|cursor|codex` environment
assignment in each hook definition; without `AGENT`, capture and release are silent
pass-throughs. Run `hooks-compare setup` for ready-to-copy definitions for all three
harnesses. `--files` pipes one changed path per line to the validation command; `--diff`
pipes a unified Git patch. Claude and Codex captures are isolated by session. Cursor's
`stop` payload omits its conversation identifier, so Cursor uses one capture slot per
worktree and is best-effort when several conversations share that worktree.

## Agent checks

A single global registry, `~/.checks.yml`, enrolls the repositories that run checks after each agent turn and defines them — each check a `name` + a `command`, modeled on the hooks shape. Repos are matched by `path` (main working tree), so every worktree is covered; unregistered repos are skipped. Once wired as a turn-end hook (Claude or Cursor; it is dormant today, see "Hooks" above), `hooks-checks-snapshot` (for enrolled repos) hashes the changed tracked files (`checks-hash`), versions them under `~/.checks/<session>/<hash>/`, and spawns `checks-runner` detached to run the checks and write `results.json`. The agent reads them via `checks-status`; enrollment is manual — add a `path` + `checks` entry to `~/.checks.yml` by hand (see the commented example `create-local-files.sh` seeds in a fresh one). `~/.checks.local.yml` (same shape) overlays a repo's checks by name for machine-specific checks.

| Script | What it does |
|--------|--------------|
| `checks-hash` | Stable content hash of tracked working-dir changes vs `HEAD` |
| `checks-config` | Resolve a repo's checks from `~/.checks.yml` (handles worktrees); `--registered` for an enrolment check |
| `hooks-checks-snapshot` | Turn-end hook (Claude and Cursor): version changes for enrolled repos, fire the runner (no-op if unchanged) |
| `checks-runner` | Run a snapshot's checks; `--watch` for daemon mode |
| `checks-status` | Show the latest result for a session/repo (`--json`, `--oneline`) |

Session navigation is independent of checks and of hooks, and spans both Claude Code and Cursor Agent. `claude-sessions` (`bind a` in tmux) discovers live agent sessions by **scanning tmux pane processes** — it walks each pane's process subtree looking for an agent CLI (`claude`, `cursor-agent`, aider, codex, …; the matched set is the `AGENTS` list at the top of the script) and lists every match in one fzf picker (a `cc`/`cu` tag distinguishes them). There is no state file and no hook to keep in sync: a session exists exactly while its process is alive, so the list can never go stale and needs no configuration — a bare `claude` or `cursor-agent` in any pane just shows up. Enter jumps straight to that pane (switch session → select window → select pane); the preview (`claude-session-preview`) is a live `tmux capture-pane` of the agent plus its location and cwd. `claude-sessions` still knows how to sort a pane first when its window name carries the `⊡` waiting prefix, but nothing sets that prefix today — `hooks-notify`, which used to set it on `Stop`/`Notification`, isn't currently wired (see "Hooks" above), so every session currently shows as `active`. The `hooks-session-track` hook that remains exists to record `track_name` for checks correlation and to restore a bare window name for the `claude-run` flow.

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

## Review queue

`bin/review` is a per-workspace queue of code review comments, written where you read the
code and pulled by whatever agent you are running next door. It replaced the old
`agent-comments.lua` "write comments, flush a prompt, paste it into the agent" loop: there
is no flush and no clipboard hop anymore — a comment is queued the moment you write it, and
the agent takes it from the queue.

`bin/review` is now legacy: its successor is `rvw` (Go + SQLite, `~/Projects/rvw`,
installed with `make install` into `~/go/bin/rvw`, store `~/.local/share/rvw/rvw.db`),
which keeps the same subcommands and flags but reads no environment variables — lane,
author, workspace and store are flags only. The editor plugin and the agent side both
target `rvw`; `bin/review` stays only until any pending `~/.reviews` notes are drained. The
rest of this section describes the shared model and the legacy script.

The queue is the single source of truth. `config/nvim/after/plugin/review.lua` keeps **no**
copy of it: it shells out to `rvw` for every read and acts on comments by id, so a
comment added from nvim, from a shell, or from another nvim instance shows up in all of
them. Signs are redrawn from `rvw list --format json --all-lanes --file <path>` (async, on
`BufEnter`/`BufWritePost`/`FocusGained`, or `:ReviewRefresh`).

| Piece | What it does |
|---|---|
| `review add` | Enqueue a comment on a file range, stamped with its lane and author. Code is snapshotted at add time — from disk, or from `--code-file -` when the editor holds unsaved changes (pipe the whole buffer, `--lines` slices it) |
| `review list` / `count` | Inspect the queue without dequeuing (`--file` scopes to one file — this is what draws the editor's signs; `--status pending\|pulled\|done\|rejected\|open\|all`; `--format text\|json\|ids\|count\|markdown`) |
| `review pull` | **Dequeue** and print, markdown by default. Pulled comments leave the queue, so no note is ever worked twice; `--peek` reads without draining, `--limit`/`--id` take a subset |
| `review resolve` / `reject` | Record what became of a comment and who decided. `reject` requires `--note` — a silent decline is the thing this prevents. A decided comment cannot be re-decided |
| `review show` / `edit` / `drop` / `clear` | Act on queued comments by id, or drop them in bulk |
| `review workspaces` / `path` | Where comments are waiting, and which file backs this workspace's queue |

A comment's life is `pending` → `pulled` → `done` | `rejected`; `open` selects everything
raised but not yet decided. `pull` says a comment was handed over, `resolve`/`reject` say
what became of it — that pair is the accountability record, and it is why `clear`/`drop`
(which delete with no decision) are forbidden to agents.

Workspace resolution: `--workspace PATH` (accepted before or after the subcommand), then
`$REVIEW_WORKSPACE`, then the git toplevel of `$PWD` (so each worktree is its own queue),
then `$PWD`.

**Lanes** divide a single workspace, because one working tree can carry several branches at
once (GitButler). A comment records its lane (`--lane NAME`, else `$REVIEW_LANE`) and a
pinned session sees only that lane. Scoping is deliberately **strict**: a pull pinned to a
lane never takes an unlaned comment or another lane's, since `pull` dequeues and a comment
swallowed by the wrong session is a comment lost. An empty pinned pull says on stderr how
many are waiting elsewhere, so nothing starves quietly; `--all-lanes` widens it, and an
unpinned session (the editor) sees everything. Authorship works the same way: `--author
WHO`, else `$REVIEW_AUTHOR` (what an agent sets), else `$USER` — so a comment from nvim is
attributed to you and one from a reviewing agent to it. The store is `$REVIEW_HOME` (default `~/.reviews`)`/<workspace-slug>/queue.json`,
one JSON file per workspace, written atomically under an `flock` so concurrent editors and
agents cannot lose a comment. Ids (`r1`, `r2`, …) are per-workspace and never reused. Pulled
comments stay in the file as a bounded archive (`list --status pulled`), which is why they
survive a `clear` of the pending queue.

Editor commands: `:ReviewAdd` (range-aware, `<CR>` in Visual mode), `:ReviewList`
(`<leader>co`), `:ReviewEdit` (`<leader>ce`), `:ReviewDelete` (`<leader>cd`), `:ReviewClear`
(`<leader>cx`), `:ReviewRefresh` (`<leader>cr`), `:ReviewSubmit <decision>`. `$RVW_CMD`
overrides which binary the plugin calls (default `rvw`) — e.g. a wrapper running
`rvw --db <scratch>.db "$@"` to test against a throwaway store. The editor passes no
`--lane`, so comments added from nvim are unlaned. Tests: `bats test_bin/review-nvim.bats`.

Doom Emacs has a port, `config/doom/review.el` (loaded from `config.el`): same stateless
model and `$RVW_CMD`, marks in the right fringe (right margin under `-nw`), input buffer
saved with `C-c C-c`/`C-s`, list in a `grep-mode` buffer. Keys: visual `RET` adds, `SPC r`
prefix for `a`dd/`o` list/`e`dit/`d` withdraw/`r`efresh/`s`ubmit. `rvw` has no `drop` or
`clear`, so "delete" is a withdraw (`rvw reject ID --note`) and there is no clear.

Zed has a port too, `bin/zed-review`, run as Zed tasks from `config/zed/tasks.json`. Zed
has no gutter API, so it draws no signs. It reads the selection from the task environment
(`ZED_FILE`, `ZED_ROW`, `ZED_SELECTED_TEXT`) and takes the comment text in a Zed tab opened
with `zed --existing --wait`. Delete is a withdraw (`rvw reject --note`), as in Doom. Tests:
`bats test_bin/zed-review.bats`.

On the agent side, the `rvw` plugin (`/plugin install rvw@rvw`, skill `rvw:rvw`, source in
`~/Projects/rvw/skills/rvw/`) covers both directions: working the queue (`rvw pull`, then
`resolve`/`reject` by id) and reviewing code to leave comments for another agent
(`rvw add` + `rvw submit`). Nothing in this repo wraps it. Legacy script tests:
`bats test_bin/review.bats`.

## GitButler provenance hooks

`bin/hooks-gitbutler-stop` and `bin/hooks-gitbutler-git` enforce GitButler-provenance-style commits in repos with a `.git/gitbutler/` dir: `hooks-gitbutler-stop` (`Stop`) blocks a turn from ending while the tree is dirty; `hooks-gitbutler-git` (`PreToolUse` on Bash) denies raw git write commands, requiring the `but` CLI for mutations. Neither is currently wired (see "Hooks" above) — both are dormant scripts today.

## Engineering vault auto-commit

`~/engineering` is meant to be a git repo whose changes are committed automatically after every agent turn, so the commit never depends on the agent remembering to do it. `hooks-engineering-autocommit` is designed as a `Stop`/`stop` hook for both Claude and Cursor — but per "Hooks" above, it's currently a dormant script, so this auto-commit is **not currently running**. Once wired, it targets the **fixed** vault path (not the session cwd, since the vault is an additional working dir editable from any session): if the tree is dirty it `git add -A` + commits with a `vault: auto-commit N file(s) — <stamp>` message tagged with the harness and session id; if clean it no-ops fast. Concurrent turn-end hooks across sessions are serialised by an atomic `mkdir` lock under `.git/` (stale locks >60s reclaimed); a contender just bails, since the holder's commit or the next turn covers its changes.

`init-engineering-repo.sh` (part of `setup.sh`) idempotently creates the repo, writes `.gitignore` (`.trash/`, Obsidian `workspace*.json`/`cache`, `.DS_Store`), and seeds the first commit. Commits stay local — nothing is pushed. There is no single per-machine override switch anymore (that was `~/.agent-hooks.local.yml`, retired with `hooks-runner`); pausing this on one machine means overriding the hook at the harness's own local-settings layer.

## Neovim config

Entry point: `config/nvim/init.lua` → loads `config/options`, `config/keymaps`, `config/autocmds`, `config/pack`.

Plugins are managed by Neovim's native `vim.pack` (0.12+), pinned in `config/nvim/nvim-pack-lock.json`. `config/pack.lua` installs and loads plugins at startup with one `vim.pack.add`. It then sources every file in `lua/plugins/` by path; these files are plain setup code, not specs. Plugins that load only for one filetype are added with a no-op `load`, and their `after/ftplugin/<ft>.lua` loads them through `require("utils").packadd(names, setup)`. That helper runs once per session and replays the FileType autocmds the plugin registered, so the first buffer does not miss them. Build steps (`make`, `:TSUpdate`) run from a `PackChanged` autocmd. Leader is `<Space>`, local leader is `,`.

`lua/transient/` is a local, dependency-free key-menu engine (hydra-style repeat plus
which-key-style discovery): `t.menu(trigger, mode)` makes a root and `menu:on(key, desc[, action])`
adds a child menu or an action. `node.lua` holds the two node kinds, `engine.lua` the blocking
`getcharstr()` stack loop, `layout.lua` the pure layout, and `strip.lua` the default bottom-strip
renderer (`setup({ renderer = { show, close } })` swaps it). Triggers are expr mappings so
operator-pending mode can be cancelled with `<Esc>` and the operator retyped by the action.
The example menus are in `lua/plugins/transient.config.lua` on `<leader>m`. It does not replace
which-key yet. Its headless Lua suites live in `tests/transient/` and run through
`bats test_bin/transient-nvim.bats`.

## Tmux inactive-pane dimming

`bin/tmux-dim-panes` dims inactive panes by setting `window-style` to the theme's fg blended
`@dim-inactive-amount` percent (default 30) toward its bg, and `window-active-style` to
`fg=terminal` (an active pane with `default` style would inherit the dim). `tmux.conf` runs
`tmux-dim-panes init`, which applies it and installs hooks (slot `[77]`) that re-apply on
attach, focus-in and, on tmux >= 3.6, light/dark theme changes. `prefix C-d` toggles it.
Options: `@dim-inactive`, `@dim-inactive-amount`, `@dim-inactive-theme` (auto|light|dark),
`@dim-inactive-{light,dark}-{fg,bg}` (defaults: the cursorized palette). Only default colors
dim; programs that paint their own colors (Neovim) stay unchanged. Tests:
`bats test_bin/tmux-dim-panes.bats` (starts a throwaway tmux server).

## Zed config

`config/zed/` ports the Neovim + tmux setup to Zed: `settings.json` (options), `keymap.json`
(nvim leader maps plus the tmux `ctrl-a` prefix), `tasks.json` (lazygit, tests, rvw), and
`themes/cursorized.json` (the cursorized palette from `colors/cursorized.lua`). Terminals and
agents live as center tabs so `ctrl-h/j/k/l` crosses code and agents as tmux did.
`config/zed/README.md` maps each binding to its origin and lists what Zed cannot reproduce.

## Key environment variables (set in `.zshenv`)

| Variable | Purpose |
|----------|---------|
| `ENGINEERING_HOME` | Engineering knowledge-base vault (`~/engineering`) |
| `NOTES_HOME` | Daily notes dir |
| `JOURNALS_HOME` | Obsidian vault |
| `WORKLOG_PATH` | Obsidian worklog file |
| `HORSES_PATH` / `KNOWLEDGE_KB_PATH` | Horses knowledge-base engine |
| `PERSONAL_SESSIONS_DIR` | AI session artifacts (`~/engineering/.ai-sessions`) |

## Engineering knowledge base

The vault is `$ENGINEERING_HOME` (`.zshenv`, default `~/engineering`) — the local KB vault (markdown + `[[wikilinks]]`). Every script and skill that touches it resolves `${ENGINEERING_HOME:-$HOME/engineering}`. Nothing hardcodes the path.

| Section | Owner | Holds |
|---|---|---|
| `issues/` | `issue` skill | Tracked work items, one delta each |
| `artifacts/` | The workflow that records the evidence | Raw evidence and observations. An issue may link them. |
| `spikes/` | `spike` skill | Answered unknowns |
| `projects/` | `project` skill | Stable project summary, context, data map, questions, and canonical links |
| `workflows/` | `biz-workflows` skill | Standalone canonical business and system workflow diagrams |

Skills and agents speak the user's ubiquitous language rather than coined terms. The
glossary at `~/GLOSSARY.md` (home directory, outside the vault, owned by `vocabulary`) holds
one semiotic triangle per term: symbol (the word and its aliases), concept (what the user
means), and referent (the thing it points to). The `vocabulary` skill lists the sources, in
order: the user's words, the glossary, the project brief, `workflows/` and `spikes/`, then
the area's code and docs. Each is used only if
it exists; nothing depends on a dedicated knowledge agent.

A brief lives at `projects/<slug>.md`, named by a stable bare slug. An issue names its
project in optional `project:` frontmatter, and `members.sh` derives membership. The brief
keeps no issue list. An issue holds a delta. A brief holds stable context and links the
canonical workflow files owned by `biz-workflows`.

### A skill is code, never a store

A skill directory holds `SKILL.md`, `references/`, `scripts/`, and `assets`. Nothing else.
A skill that needs durable storage uses the existing owner above instead of inventing a path.
Ephemeral output stays out of the vault and can use `/tmp`.
