function testf --description 'Run the test runner for a file in a backend-services repo'
    # The logic lives in ~/.zhelpers (zsh), shared with vim-test's transformation.
    if not command -q zsh; or not test -r $HOME/.zhelpers
        echo 'testf: needs zsh and ~/.zhelpers' >&2
        return 1
    end
    zsh -c 'source ~/.zhelpers && testf "$@"' testf $argv
end
