---
paths:
  - "bin/pele"
  - "config/nvim/shims/**"
  - "test_bin/pele.bats"
  - "test_bin/nvim-mmdc-shim.bats"
---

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
