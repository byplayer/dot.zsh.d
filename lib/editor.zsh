# emacs config
# alias emacs='XMODIERS="@im=none" LC_CTYPE="ja_JP.utf8" emacs 2>/dev/null'


alias ec="emacsclient"

function ecn {
    # usage: ecn FILE [LINE[:COLUMN]] or ecn FILE:LINE[:COLUMN]
    local -a args match mbegin mend
    local MATCH MBEGIN MEND

    if [[ $# -eq 2 ]]; then
        args=("+$2" "$1")
    elif [[ $1 =~ '^([^:]+):([0-9]+(:[0-9]+)?)(:.*)?$' ]]; then
        args=("+$match[2]" "$match[1]")
    else
        args=("$@")
    fi

    # do not let a file name be taken as an option (e.g. --eval)
    [[ $args[-1] == -* ]] && args[-1]=./$args[-1]
    emacsclient -n "${args[@]}"
}

case ${OSTYPE} in
  darwin*)
    export EDITOR"=code --wait"
    alias emacs='open -a /Applications/Emacs.app'
    ;;
  *)
    alias emacs='XMODFIERS="@im=none" emacs 2>/dev/null'
    export EDITOR="code --wait"
    ;;
esac

export ALTERNATE_EDITOR="code"
