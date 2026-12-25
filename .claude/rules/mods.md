---
paths:
  - ".claude/mods/**"
  - ".claude/settings.json"
---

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
