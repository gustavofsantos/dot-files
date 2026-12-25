---
paths:
  - "config/fish/**"
  - ".zshrc"
  - ".zshenv"
  - ".zhelpers"
---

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
