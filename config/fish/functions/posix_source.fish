function posix_source --description 'Load the variables a POSIX-sh file exports into fish'
    # bash sources the file with allexport on and prints the resulting
    # environment; fish copies back every variable that is new or changed.
    if test (count $argv) -ne 1; or not test -r $argv[1]
        echo 'usage: posix_source <file>' >&2
        return 2
    end
    command -q bash; or begin
        echo 'posix_source: bash not found' >&2
        return 1
    end

    set -l skip _ PWD OLDPWD SHLVL BASH_EXECUTION_STRING
    bash -c 'set -a; source "$1" >/dev/null; env -0' posix_source $argv[1] | while read -lz entry
        set -l kv (string split -m 1 = -- $entry)
        set -l name $kv[1]
        contains -- $name $skip; and continue
        string match -qr '^[A-Za-z_][A-Za-z0-9_]*$' -- $name; or continue
        set -q $name; and test "$$name" = "$kv[2]"; and continue
        if test $name = PATH
            set -gx PATH (string split : -- $kv[2])
        else
            set -gx $name $kv[2]
        end
    end
end
