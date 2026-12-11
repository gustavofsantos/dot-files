function fish_user_key_bindings
    # fzf: Ctrl-T files, Ctrl-R history, Alt-C cd (needs fzf >= 0.48, mise has latest).
    command -q fzf; and fzf --fish 2>/dev/null | source

    # IGNORE_EOF: Ctrl-D on an empty prompt must not close the shell (and its
    # tmux pane), since Ctrl-D also scrolls tmux copy-mode.
    bind -M insert \cd delete-char
    bind -M default \cd delete-char
end
