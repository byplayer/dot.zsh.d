export PATH=${HOMEBREW_PREFIX}/opt/fzf/bin:$PATH
export MANPATH=${HOMEBREW_PREFIX}/opt/fzf/share/man:`manpath -q`

export FZF_TMUX_HEIGHT=60

# to support ** completion and kill completion
#
#   kill <TAB>
#   cd ../**<TAB>
#   emacs **<TAB>
if [ -f ${HOMEBREW_PREFIX}/opt/fzf/shell/completion.zsh ]; then
  source ${HOMEBREW_PREFIX}/opt/fzf/shell/completion.zsh
fi

export FZF_DEFAULT_OPTS='--border --ansi --reverse --exit-0'
export FZF_DEFAULT_OPTS=$FZF_DEFAULT_OPTS' --color=fg:000000,bg:#ffffff,hl:#177899 --color=fg+:#ffffff,bg+:#008cd7,hl+:#adebff --color=info:#afaf87,prompt:#cc0058,pointer:#d5abff --color=marker:#77e304,spinner:#a64cff,header:#87afaf'

__fzf_is_binary() {
  a=$(file --mime "$1" | grep "charset=binary")
  if [ -n "$a" ]; then return 0; fi
  return 1
}

__fzf_use_tmux__() {
  [ -n "$TMUX_PANE" ] && [ "${FZF_TMUX:-0}" != 0 ] && [ ${LINES:-40} -gt 15 ]
}

__fzfcmd() {
  __fzf_use_tmux__ &&
    echo "fzf-tmux -d${FZF_TMUX_HEIGHT:-40%}" || echo "fzf"
}

# CTRL-G C for cdr
function fzf-cdr () {
  # 存在チェックは表示時に行わず、cdr の履歴をそのまま全件表示する（高速）。
  # 存在しないディレクトリの掃除は cd 時に非同期で行う（lib/cdr.zsh 参照）。
  local selected_dir=$(cdr -l | sed -E 's/^[0-9]+ +//' \
    | $(__fzfcmd) --query "$LBUFFER")
  if [ -n "$selected_dir" ]; then
    BUFFER="cd ${selected_dir}"
    zle accept-line
  fi
  zle clear-screen
}
zle -N fzf-cdr
bindkey "^gc" fzf-cdr

# overwite to add accept-line and preview option
__fzf_generic_path_completion() {
  local base lbuf compgen fzf_opts suffix tail fzf dir leftover matches
  base=$1
  lbuf=$2
  compgen=$3
  fzf_opts=$4
  suffix=$5
  tail=$6
  fzf="$(__fzfcmd_complete)"

  setopt localoptions nonomatch
  eval "base=$base"
  [[ $base = *"/"* ]] && dir="$base"
  while [ 1 ]; do
    if [[ -z "$dir" || -d ${dir} ]]; then
      leftover=${base/#"$dir"}
      leftover=${leftover/#\/}
      [ -z "$dir" ] && dir='.'
      [ "$dir" != "/" ] && dir="${dir/%\//}"
      matches=$(eval "$compgen $(printf %q "$dir")" | FZF_DEFAULT_OPTS="--height ${FZF_TMUX_HEIGHT:-40%} --reverse $FZF_DEFAULT_OPTS $FZF_COMPLETION_OPTS" ${=fzf} ${=fzf_opts} --preview 'if [ -d {} ] ; then ; echo {} is directory ; tree -C {} | head -200; elif [ $(file --mime {} 2> /dev/null > /dev/null) ] ; then echo {} is binary ; else highlight -l -s olive -O truecolor --force {} | head -500 ; fi' -q "$leftover" | while read item; do
        echo -n "${(q)item}$suffix "
      done)
      matches=${matches% }
      if [ -n "$matches" ]; then
        LBUFFER="$lbuf$matches$tail"
        zle accept-line
      fi
      zle reset-prompt
      break
    fi
    dir=$(dirname "$dir")
    dir=${dir%/}/
  done
}

# git log command
# usage: _fzf_git_log <git subcommand or alias>
_fzf_git_log ()
{
  git $1 | \
   fzf --ansi --no-sort --reverse --tiebreak=index --preview \
   'f() { set -- $(echo -- "$@" | grep -o "[a-f0-9]\{7\}"); [ $# -eq 0 ] || git show --color=always $1 ; }; f {}' \
   --bind "j:down,k:up,alt-j:preview-down,alt-k:preview-up,ctrl-f:preview-page-down,ctrl-b:preview-page-up,q:abort,ctrl-m:execute:
                (grep -o '[a-f0-9]\{7\}' | head -1 |
                xargs -I % sh -c 'git show --color=always % | less -R') << 'FZF-EOF'
                {}
    FZF-EOF" --preview-window=down:60%
}

fzf-git-log () { _fzf_git_log lg }
fzf-git-log-all () { _fzf_git_log lga }

alias glg=fzf-git-log
alias glga=fzf-git-log-all

# ag + fzf
function fzf-ag () {
  if [ -z "$1" ]; then
    echo 'Usage: fzf-ag PATTERN'
    return 0
  fi
  local result file line
  # The file name may contain ":" and end up in {2}. Accept only digits there,
  # because $(( )) would run a command substitution in it.
  result=$(ag -- "$1" | fzf --delimiter : --preview-window=down:50% --preview 'l={2}; case $l in ""|*[!0-9]*) l=1;; esac; highlight -l -s github -O truecolor --force -- {1} | tail -n +$(( l > 3 ? l - 3 : 1 ))')
  file=${result%%:*}
  line=${${result#*:}%%:*}
  [[ $file == -* ]] && file=./$file
  if [ -n "$file" ]; then
    print -r -- code -g "${file}:${line}"
    code -g "${file}:${line}"
  fi
}
alias fag=fzf-ag
