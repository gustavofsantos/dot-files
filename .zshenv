export XDG_CONFIG_HOME="$HOME/.config"
export XDG_CACHE_HOME="$HOME/.cache"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_STATE_HOME="$HOME/.local/state"

export EDITOR='nvim'
export VISUAL='nvim'

export GOPATH="$HOME/go"
export PATH="$GOPATH/bin:$PATH"

export HOMEBREW_NO_AUTO_UPDATE=1
export HOMEBREW_NO_ENV_HINTS=1

export ENGINEERING_HOME="$HOME/engineering"
export PERSONAL_SESSIONS_DIR="$ENGINEERING_HOME/.ai-sessions"
export GEM_HOME="$HOME/.gem"
export ANDROID_HOME="$HOME/Android/Sdk"
export PNPM_HOME="$HOME/.local/share/pnpm"
export NVM_DIR="$HOME/.nvm"
export NOTES_HOME="$HOME/Notes"
export JOURNALS_HOME="$HOME/Documents/Obsidian/vault/"
export WORKLOG_PATH="$HOME/Documents/Obsidian/vault/worklog.md"
export MEMORY_FILE_PATH="$HOME/.llm_memory.txt"
export TURSO_HOME="$HOME/.turso"
export OLLAMA_API_BASE="http://127.0.0.1:11434"
export DENO_INSTALL="$HOME/.deno"
# export AMP_TOOLBOX="$HOME/.bin"
export HORSES_PATH="$HOME/Horses"
export KNOWLEDGE_KB_PATH="$HORSES_PATH"
export VALE_CONFIG_PATH="$HOME/.config/vale/.vale.ini"
export PATH="$DENO_INSTALL/bin:$PATH"
export PATH="$HOME/.poetry/bin:$PATH"

export PATH="$PNPM_HOME:$PATH"
export PATH=$PATH:"$HOME"/.local/bin
export PATH=$PATH:"$HOME"/.cargo/bin
export PATH=$PATH:"$HOME"/.bin
export PATH=$PATH:"$HOME"/bin
export PATH=$PATH:"$HOME"/.gem/bin
export PATH=$PATH:"$TURSO_HOME"
# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
export PATH="$HOME/.git-ai/bin:$PATH"



# pnpm
export PNPM_HOME="$HOME/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac
# pnpm end

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

. "$HOME/.cargo/env"
