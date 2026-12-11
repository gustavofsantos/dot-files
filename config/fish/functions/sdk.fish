function sdk --description 'SDKMAN through bash, keeping the PATH it leaves'
    set -q SDKMAN_DIR; or set -gx SDKMAN_DIR $HOME/.sdkman
    if not test -r $SDKMAN_DIR/bin/sdkman-init.sh
        echo 'sdk: SDKMAN is not installed' >&2
        return 1
    end
    # Run sdk in bash, then carry its PATH and *_HOME variables back, so
    # `sdk use` and `sdk env` change this shell the way they did in zsh.
    set -l state (mktemp)
    bash -c 'source "$SDKMAN_DIR/bin/sdkman-init.sh" && sdk "$@"; status=$?; env -0 > "$0"; exit $status' $state $argv
    set -l code $status
    while read -lz entry
        set -l kv (string split -m 1 = -- $entry)
        switch $kv[1]
            case PATH
                set -gx PATH (string split : -- $kv[2])
            case '*_HOME' SDKMAN_CANDIDATES_DIR SDKMAN_DIR
                set -gx $kv[1] $kv[2]
        end
    end <$state
    rm -f $state
    return $code
end
