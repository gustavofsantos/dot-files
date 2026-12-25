---
paths:
  - "bin/hooks-*"
  - "bin/checks-*"
  - "bin/claude-*"
  - "bin/tap-hook"
  - ".codex/**"
  - ".cursor/hooks.json"
  - ".claude/settings.json"
  - "scripts/init-engineering-repo.sh"
  - "test_bin/*"
---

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

## GitButler provenance hooks

`bin/hooks-gitbutler-stop` and `bin/hooks-gitbutler-git` enforce GitButler-provenance-style commits in repos with a `.git/gitbutler/` dir: `hooks-gitbutler-stop` (`Stop`) blocks a turn from ending while the tree is dirty; `hooks-gitbutler-git` (`PreToolUse` on Bash) denies raw git write commands, requiring the `but` CLI for mutations. Neither is currently wired (see "Hooks" above) — both are dormant scripts today.

## Engineering vault auto-commit

`~/engineering` is meant to be a git repo whose changes are committed automatically after every agent turn, so the commit never depends on the agent remembering to do it. `hooks-engineering-autocommit` is designed as a `Stop`/`stop` hook for both Claude and Cursor — but per "Hooks" above, it's currently a dormant script, so this auto-commit is **not currently running**. Once wired, it targets the **fixed** vault path (not the session cwd, since the vault is an additional working dir editable from any session): if the tree is dirty it `git add -A` + commits with a `vault: auto-commit N file(s) — <stamp>` message tagged with the harness and session id; if clean it no-ops fast. Concurrent turn-end hooks across sessions are serialised by an atomic `mkdir` lock under `.git/` (stale locks >60s reclaimed); a contender just bails, since the holder's commit or the next turn covers its changes.

`init-engineering-repo.sh` (part of `setup.sh`) idempotently creates the repo, writes `.gitignore` (`.trash/`, Obsidian `workspace*.json`/`cache`, `.DS_Store`), and seeds the first commit. Commits stay local — nothing is pushed. There is no single per-machine override switch anymore (that was `~/.agent-hooks.local.yml`, retired with `hooks-runner`); pausing this on one machine means overriding the hook at the harness's own local-settings layer.
