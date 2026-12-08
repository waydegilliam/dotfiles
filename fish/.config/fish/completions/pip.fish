function __fish_complete_pip
    set -lx COMP_WORDS (commandline -cpo) (commandline -ct)
    set -lx COMP_CWORD (math (count $COMP_WORDS) - 1)
    set -lx PIP_AUTO_COMPLETE 1
    string split ' ' -- (command pip)
end
complete -fa "(__fish_complete_pip)" -c pip
