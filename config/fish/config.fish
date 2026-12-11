# The fish side of ~/.zshrc. Environment and PATH live in conf.d/env.fish (the
# ~/.zshenv equivalent), functions in functions/ (autoloaded on first use).

# Homebrew (macOS, then Linuxbrew) before mise, so mise's tools win.
for brew in /opt/homebrew/bin/brew /home/linuxbrew/.linuxbrew/bin/brew
    if test -x $brew
        $brew shellenv fish | source
        break
    end
end

# Other installers that ship a fish env file. Their bin dirs are already on
# PATH from conf.d/env.fish; these files only add whatever else they set.
for env_file in \
        $HOME/.cargo/env.fish \
        $HOME/.deno/env.fish \
        $HOME/.nix-profile/etc/profile.d/nix.fish
    test -r $env_file; and source $env_file
end

# mise: full activation (tools follow the directory) in interactive shells,
# shims for scripts and `fish -c`.
if command -q mise
    if status is-interactive
        mise activate fish | source
    else
        mise activate fish --shims | source
    end
end

# ~/.local_envs is the POSIX-sh env file ~/.zshrc sourced; fish reads its
# exports through bash.
test -r $HOME/.local_envs; and posix_source $HOME/.local_envs

if status is-interactive
    set -g fish_greeting

    # Vi keys, as zsh had: zle picks vi mode when $EDITOR contains "vi".
    # The fzf and Ctrl-D bindings go on top in functions/fish_user_key_bindings.fish.
    set -g fish_key_bindings fish_vi_key_bindings
    set -g fish_cursor_default block
    set -g fish_cursor_insert line
    set -g fish_cursor_replace_one underscore
    set -g fish_cursor_visual block

    # SHARE_HISTORY: every prompt merges what other sessions wrote.
    # (Duplicates are already dropped and no history file needs sizing.)
    function __dotfiles_history_merge --on-event fish_prompt
        history merge
    end

    command -q zoxide; and zoxide init fish | source
    command -q starship; and starship init fish | source
    command -q but; and but completions fish 2>/dev/null | source

    # Aliases that replace a command keep its name, so they stay functions.
    alias vim nvim
    alias ls 'eza --icons -w 80'
    alias emacs "emacsclient -c -a 'emacs'"
    alias em 'emacs -nw'

    # Shorthands are abbreviations: they expand in place when you press space.
    abbr -a v nvim
    abbr -a g git
    abbr -a jest 'npx jest'
    abbr -a prisma 'npx prisma'
    abbr -a rt 'npm run test'
    abbr -a wez 'flatpak run org.wezfurlong.wezterm'
    abbr -a trename 'tmux rename-session'
    abbr -a dka 'docker stop (docker ps -q)'
    abbr -a ll 'ls -lhF --color'
    abbr -a la 'ls -lahF --color'
    abbr -a lsd "ls -lhF --color | grep --color=never '^d'"
    abbr -a hm home-manager
    abbr -a nxe nix-env
    abbr -a lza 'eza --icons -1 -a -l --total-size'
    abbr -a zj zellij
    abbr -a eee tmux-sessionizer
    # `..` needs nothing: fish cds into a directory typed as a command (AUTOCD).
    # GO, gogh, testf and sdk are in functions/.

    # Machine-specific fish config (env vars, abbreviations, secrets): the
    # fish counterpart of ~/.zshlocal, created empty by create-local-files.sh.
    test -r $HOME/.fishlocal; and source $HOME/.fishlocal
end
