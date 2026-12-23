# ベルを鳴らさない。
setopt no_beep

# バックグラウンドジョブが終了したらすぐに知らせる。
setopt no_tify

# cdでpushdする。
setopt auto_pushd

# ディレクトリ名でcd
setopt auto_cd

# 間違えたら訂正を出す
setopt correct

# キーをemacs風に
bindkey -e

# freemind
export PATH=/opt/freemind:$PATH

# mysql
export PATH=/usr/local/mysql/bin:$PATH
export MANPATH=/usr/local/mysql/man:$MANPATH
export LD_LIBRARY_PATH=/usr/local/mysql/lib/mysql${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}

# tmux
export PATH=/opt/tmux/bin:$PATH
export MANPATH=/opt/tmux/share/man:$MANPATH

# less color option
export LESS='-R'

# use 256 color in terminal (keep dumb/emacs, which prompt.zsh checks for tramp)
[[ $TERM == (dumb|emacs) ]] || export TERM=xterm-256color

# alias 設定
case ${OSTYPE} in
darwin*)
  export PATH=${HOMEBREW_PREFIX}/opt/coreutils/libexec/gnubin/:$PATH
  export MANPATH=${HOMEBREW_PREFIX}/opt/coreutils/libexec/gnuman:$MANPATH
  export PATH=${HOMEBREW_PREFIX}/opt/findutils/libexec/gnubin:$PATH
  export PATH=${HOMEBREW_PREFIX}/opt/grep/libexec/gnubin:$PATH
  export PATH=${HOMEBREW_PREFIX}/opt/make/libexec/gnubin:$PATH
  export PATH=${HOMEBREW_PREFIX}/opt/gcc/bin:$PATH
  export PATH=${HOMEBREW_PREFIX}/opt/mysql@8.0/bin:$PATH
  fpath=(${HOMEBREW_PREFIX}/share/zsh/site-functions $fpath)
  ;;
esac

# zsh-completions
fpath=(~/.zsh.d/plugins/zsh-completions/src $fpath)
fpath=(/usr/local/share/zsh/site-functions $fpath)

# syntax highlighting is sourced from lib_after_plugin/ so it loads after
# compinit and all widget definitions (it must wrap existing ZLE widgets)

EZA_COLORS="uu=38;5;124:ux=38;5;30:ue=38;5;30:ur=38;5;124:uw=38;5;160"
EZA_COLORS+=":gu=38;5;172"
EZA_COLORS+=":nk=38;5;31"
EZA_COLORS+=":ex=38;5;30"
EZA_COLORS+=":sc=38;5;166"
EZA_COLORS+=":bu=38;5;3"
EZA_COLORS+=":cr=38;5;28"
EZA_COLORS+=":*.rb=38;5;124:*.md=38;5;52"
EZA_COLORS+=":*.rs=38;5;88"
EZA_COLORS+=":*.bk=38;5;245"
EZA_COLORS+=":tm=38;5;245"
export EZA_COLORS

alias ls="eza -g --icons --git"

alias cd_gtop='cd `git top`'

# tmux
alias tmux="tmux -2"

# add path private scripts
export PATH=~/.bin:$PATH

function ymd_date() {
  date +%Y%m%d
}

function copy_basename() {
  emulate -L zsh
  local url="$1"
  local path="${url%%\?*}"
  local copy_name="${path##*/}"
  printf '%s' "$copy_name" | /usr/bin/pbcopy
  print -r -- "$copy_name"
}

# use custom emacs
export PATH=/opt/emacs/bin:${PATH}
