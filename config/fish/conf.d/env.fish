# Environment for every fish (login, interactive or script): the fish side of
# ~/.zshenv. conf.d/ runs before config.fish, so everything below is already
# set when config.fish wires up brew, mise and the interactive tools.

set -gx XDG_CONFIG_HOME $HOME/.config
set -gx XDG_CACHE_HOME $HOME/.cache
set -gx XDG_DATA_HOME $HOME/.local/share
set -gx XDG_STATE_HOME $HOME/.local/state

set -gx EDITOR nvim
set -gx VISUAL nvim

set -gx GOPATH $HOME/go

set -gx HOMEBREW_NO_AUTO_UPDATE 1
set -gx HOMEBREW_NO_ENV_HINTS 1

set -gx ENGINEERING_HOME $HOME/engineering
set -gx PERSONAL_SESSIONS_DIR $ENGINEERING_HOME/.ai-sessions
set -gx GEM_HOME $HOME/.gem
set -gx ANDROID_HOME $HOME/Android/Sdk
set -gx PNPM_HOME $HOME/.local/share/pnpm
set -gx NVM_DIR $HOME/.nvm
set -gx NOTES_HOME $HOME/Notes
set -gx JOURNALS_HOME $HOME/Documents/Obsidian/vault/
set -gx WORKLOG_PATH $HOME/Documents/Obsidian/vault/worklog.md
set -gx MEMORY_FILE_PATH $HOME/.llm_memory.txt
set -gx TURSO_HOME $HOME/.turso
set -gx OLLAMA_API_BASE http://127.0.0.1:11434
set -gx DENO_INSTALL $HOME/.deno
set -gx HORSES_PATH $HOME/Horses
set -gx KNOWLEDGE_KB_PATH $HORSES_PATH
set -gx VALE_CONFIG_PATH $HOME/.config/vale/.vale.ini
set -gx BUN_INSTALL $HOME/.bun

# PATH, in the same final order ~/.zshenv builds. --path edits $PATH itself
# (not the universal fish_user_paths), so nothing persists between machines;
# directories that don't exist are skipped, and existing entries aren't doubled.
fish_add_path --path \
    $HOME/.git-ai/bin \
    $BUN_INSTALL/bin \
    $PNPM_HOME \
    $HOME/.poetry/bin \
    $DENO_INSTALL/bin \
    $GOPATH/bin
fish_add_path --path --append \
    $HOME/.local/bin \
    $HOME/.cargo/bin \
    $HOME/.bin \
    $HOME/bin \
    $HOME/.gem/bin \
    $TURSO_HOME

# SDKMAN's current candidates (java, gradle, kotlin…) go first, as
# sdkman-init.sh puts them. `sdk` itself is a bash function: see functions/sdk.fish.
set -q SDKMAN_DIR; or set -gx SDKMAN_DIR $HOME/.sdkman
for candidate in $SDKMAN_DIR/candidates/*/current/bin
    fish_add_path --path $candidate
end
