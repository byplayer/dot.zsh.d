autoload -Uz add-zsh-hook
zmodload zsh/system 2> /dev/null

# for async update right prompt
mkdir -p ${TMPPREFIX}

RPROMPT_WORK_FNAME=zsh_prompt_hook.$$
RPROMPT_WORK=${TMPPREFIX}/${RPROMPT_WORK_FNAME}

# FD for zle-based async notification. zle -F callbacks run in widget
# context, so $BUFFER / $KEYMAP are accessible there (unlike TRAPUSR2).
typeset -g _prompt_async_fd=${_prompt_async_fd:-}

function _prompt_is_in_git {
  if git rev-parse 2> /dev/null; then
    echo true
  else
    echo false
  fi
}

function _prompt_git_branch_name {
  echo $(git symbolic-ref --short HEAD 2> /dev/null || git rev-parse --short HEAD 2> /dev/null)
}

function _prompt_git_staged {
  if ! git diff --staged --no-ext-diff --ignore-submodules --quiet --exit-code 2> /dev/null ; then
    echo "●"
  else
    echo ""
  fi
}

function _prompt_git_unstaged {
  if ! git diff --no-ext-diff --ignore-submodules --quiet --exit-code 2> /dev/null ; then
    echo "●"
  else
    echo ""
  fi
}

function _prompt_git_untracked {
  if [[ -z $(git ls-files --other --exclude-standard 2> /dev/null) ]] ; then
    echo ""
  else
    echo "●"
  fi
}

function _prompt_git_not_pushed()
{

    if [ "$(git rev-parse --is-inside-work-tree 2>/dev/null)" = "true" ] \
       && [ "$(git remote | wc | awk '{print $1;}' 2>/dev/null)" -ne "0" ] ; then
    head="$(git rev-parse HEAD 2>/dev/null)"
    for x in $(git rev-parse --remotes)
    do
      if [ "$head" = "$x" ]; then
        return 0
      fi
    done
    echo "▲"
  fi
  return 0
}



function _git_stat_update {
  if [ $(_prompt_is_in_git) = "true" ] ; then
    if [ ! -d {TMPPREFIX} ]; then
      mkdir -p ${TMPPREFIX}
    fi

    echo $(pwd) > ${RPROMPT_WORK}
    echo -n "%F{${RPROMPT_FG_COLOR}}[" >> ${RPROMPT_WORK}
    echo -n "%F{${VC_BRANCH_FG}}$(_prompt_git_branch_name)" >> ${RPROMPT_WORK}
    echo -n "%F{${VC_STAGED_FG}}$(_prompt_git_staged)" >> ${RPROMPT_WORK}
    echo -n "%F{${VC_UNSTAGED_FG}}$(_prompt_git_unstaged)" >> ${RPROMPT_WORK}
    echo -n "%F{${VC_UNTRACKED_FG}}$(_prompt_git_untracked)" >> ${RPROMPT_WORK}
    echo -n "%F{${VC_UNPUSHED_FG}}$(_prompt_git_not_pushed)" >> ${RPROMPT_WORK}
    echo "%F{${RPROMPT_FG_COLOR}}:%(4~,%-1~/.../%2~,%~)]%f" >> ${RPROMPT_WORK}

    # Notify parent via inherited FD (replaces kill -USR2).
    [[ -n $_prompt_async_fd ]] && print -n -u $_prompt_async_fd x 2> /dev/null
  fi
}

function _prompt_async_setup {
  # Already set up and FD still valid
  [[ -n $_prompt_async_fd ]] && [[ -e /dev/fd/$_prompt_async_fd ]] && return

  local fifo=${TMPPREFIX}/zsh_prompt_async.$$
  command rm -f $fifo
  mkfifo $fifo 2> /dev/null || return 1

  # Open read+write so the FD never sees EOF across child writes.
  exec {_prompt_async_fd}<> $fifo
  command rm -f $fifo

  zle -F $_prompt_async_fd _prompt_async_callback
}

function _prompt_async_callback {
  local fd=$1 discard

  # Drain any buffered notification bytes non-blockingly.
  while sysread -t 0 -i $fd discard 2> /dev/null; do :; done

  if [ -f ${RPROMPT_WORK} ] ; then
    local lines
    lines=( ${(@f)"$(< ${RPROMPT_WORK})"} )
    if [[ "$lines[1]" = "$(pwd)" ]] ; then
      RPROMPT=$lines[2]
    fi
    command rm -f ${RPROMPT_WORK}

    # widget context here — $BUFFER / $KEYMAP reflect real zle state.
    # Skip reset-prompt while the user is typing or selecting in a
    # completion menu; it would otherwise clobber the display.
    if [[ -z $BUFFER ]] && [[ $KEYMAP != "menuselect" ]]; then
      zle reset-prompt
    fi
  fi
}

function _async_git_stat_update {
  RPROMPT=$RPROMPT_BASE

  _prompt_async_setup

  # fail safe to clean up dead file
  if [ -f ${RPROMPT_WORK} ] ; then
    find ${TMPPREFIX} -name ${RPROMPT_WORK_FNAME} -mmin +5 -type f -exec rm -f {} \;
  fi

  if [ ! -f ${RPROMPT_WORK} ] ; then
    _git_stat_update &!
  fi
}

add-zsh-hook precmd _async_git_stat_update


# prompt
PROMPT_FG_COLOR=black
RPROMPT_FG_COLOR=black

# git status
# untracked yellow ●
# modify    red ●
# staged   green ●
# unpush   red ▲
VC_BRANCH_FG=blue
VC_STAGED_FG=green
VC_UNSTAGED_FG=red
VC_UNTRACKED_FG=136
VC_UNPUSHED_FG=red

case ${UID} in
0)
  PROMPT_FG_COLOR=red
  ;;
*)
  PROMPT_FG_COLOR=black
  ;;
esac

PROMPT_CL_PREFIX="%F{${PROMPT_FG_COLOR}}"
PROMPT_PREFIX="${PROMPT_CL_PREFIX}"

PROMPT_CL_SUFIX="%f"
RPROMPT_CL_SUFIX="%f"

[ -n "${REMOTEHOST}${SSH_CONNECTION}" ] &&
    PROMPT_PREFIX="${PROMPT_PREFIX}%n@%m"

PROMPT="${PROMPT_PREFIX}%#${PROMPT_CL_SUFIX} "
PROMPT2="${PROMPT_CL_PREFIX}%_\$${PROMPT_CL_SUFIX} "
SPROMPT="${PROMPT_CL_PREFIX}%r is correct? [n,y,a,e]:${PROMPT_CL_SUFIX} "

RPROMPT_BASE="%F{${RPROMPT_FG_COLOR}}[%(4~,%-1~/.../%2~,%~)%f]"
RPROMPT=${RPROMPT_BASE}

# set terminal title including current directory
case "${TERM}" in
# for emacs tramp setting
dumb | emacs)
    RPROMPT=""
    PS1='%(?..[%?])%!:%~%# '
    # for tramp to not hang, need the following. cf:
    # http://www.emacswiki.org/emacs/TrampMode
    unsetopt zle
    unsetopt prompt_cr
    unsetopt prompt_subst
    add-zsh-hook -d precmd _async_git_stat_update
    (( $+functions[precmd] )) && unfunction precmd
    (( $+functions[preexec] )) && unfunction preexec
    ;;
esac
