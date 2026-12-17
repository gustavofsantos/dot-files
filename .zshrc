HISTFILE="$HOME/.zsh_history"
HISTSIZE=100000
SAVEHIST=100000

# C-d on an empty prompt must not close the shell (and its tmux pane):
# C-d also scrolls tmux copy-mode, and a pane that left copy-mode gets it.
setopt IGNORE_EOF

setopt APPEND_HISTORY
setopt SHARE_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_EXPIRE_DUPS_FIRST
setopt HIST_FIND_NO_DUPS
setopt AUTOCD
setopt NOBEEP
setopt NUMERIC_GLOB_SORT

autoload -Uz compinit
compinit -d "$XDG_CACHE_HOME/zsh/zcompdump"
zstyle ':completition:*' menu select
zstyle ':completition:*' matcher-list 'm:{a-z}={A-Za-z}'

if command -v "zoxide" &> /dev/null; then
  eval "$(zoxide init zsh)"
fi

if command -v "starship" &> /dev/null; then
  eval "$(starship init zsh)"
fi

# if command -v "sheldon" &> /dev/null; then
#   eval "$(sheldon source)"
# fi

# if command -v "pyenv" &> /dev/null; then
#   eval "$(pyenv virtualenv-init -)"
# fi

if command -v "mise" &> /dev/null; then
  eval "$(mise activate zsh)"
fi

# if command -v "fnm" &> /dev/null; then
#   eval "$(fnm env --use-on-cd --shell zsh)"
# fi

if command -v "but" &> /dev/null; then
  eval "$(but completions zsh)"
fi

# if command -v "entire" &> /dev/null; then
#   source <(entire completion zsh)
# fi

if command -v "/opt/homebrew/bin/brew" &> /dev/null; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

if command -v "/home/linuxbrew/.linuxbrew/bin/brew" &> /dev/null; then
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv zsh)"
fi

if [ -e "$HOME/.cargo/env" ]; then . "$HOME/.cargo/env";  fi
if [ -e "$HOME/.local_envs" ]; then source "$HOME/.local_envs"; fi
if [ -e "$HOME/.deno/env" ]; then . "$HOME/.deno/env"; fi
if [ -e "$HOME/.nix-profile/etc/profile.d/nix.sh" ]; then . "$HOME/.nix-profile/etc/profile.d/nix.sh"; fi
if [ -e "$HOME/.sdkman/bin/sdkman-init.sh" ]; then source "$HOME/.sdkman/bin/sdkman-init.sh"; fi
if [ -s "$NVM_DIR/nvm.sh" ]; then source "$NVM_DIR/nvm.sh"; fi
if [ -s "$NVM_DIR/bash_completion" ]; then source "$NVM_DIR/bash_completion"; fi
if [ -e "$HOME/.turso" ]; then . "$HOME/.turso/env"; fi
if [ -e "$HOME/.zshlocal" ]; then source "$HOME/.zshlocal"; fi
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# mac
if [[ -f /opt/homebrew/opt/fzf/shell/key-bindings.zsh ]]; then
  source /opt/homebrew/opt/fzf/shell/key-bindings.zsh
  source /opt/homebrew/opt/fzf/shell/completion.zsh
fi

# todo: linux

alias v="nvim"
alias vim="nvim"
alias jest="npx jest"
alias prisma="npx prisma"
alias rt="npm run test"
alias emacs="emacsclient -c -a 'emacs'"
alias em="emacs -nw"
alias wez="flatpak run org.wezfurlong.wezterm"
alias g="git"
alias trename="tmux rename-session"
alias ..="cd .."
alias dka="docker stop \$(docker ps -q)"
alias ll="ls -lhF --color"
alias la="ls -lahF --color"
alias lsd="ls -lhF --color | grep --color=never '^d'"
alias gogh="bash -c  \"\$(wget -qO- https://git.io/vQgMr)\""
alias hm="home-manager"
alias nxe="nix-env"
alias ls="eza --icons -w 80"
alias lza="eza --icons -1 -a -l --total-size"
alias zj="zellij"
alias eee="tmux-sessionizer"
alias GO="z \$(zoxide query --list | fzf)"
