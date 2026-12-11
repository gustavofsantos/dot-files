function GO --description 'Jump to a zoxide directory picked with fzf'
    set -l dir (zoxide query --list | fzf); or return
    z $dir
end
