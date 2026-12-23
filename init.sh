export ZSH_EXT_BASE=$HOME/.zsh.d

export LANGUAGE=en

# Defer compdef calls made during lib/plugin loading until after compinit.
# Plugins may both add to $fpath and call compdef; this stub lets compinit
# run last (after every fpath addition) regardless of load order.
typeset -ga _pending_compdefs
compdef() { _pending_compdefs+=("${(j: :)${(q)@}}") }

# Resolve the default MANPATH once here; lib/ and plugins/ only prepend to it.
export MANPATH="$(manpath -q)"

# Source the output of a command, e.g. `_source_cached direnv hook zsh`.
# Forking the command on every startup is slow, so its output is cached. The
# first line of the cache holds the command line and the resolved path and mtime
# of the command; the cache is rebuilt when they change (e.g. on upgrade).
# Use this only for commands whose output does not depend on the environment.
_source_cached() {
  local REPLY
  if _cache_command_output "$@"; then
    source $REPLY
  else
    eval "$("$@")"
  fi
}

# Set REPLY to an up-to-date cache file, or fail if it cannot be used.
_cache_command_output() {
  emulate -L zsh
  zmodload -F zsh/stat b:zstat 2>/dev/null || return 1

  local bin=${commands[$1]:A} dir=${XDG_CACHE_HOME:-$HOME/.cache}/zsh-init
  local -a mtime
  [[ -n $bin ]] && zstat -A mtime +mtime -- $bin 2>/dev/null || return 1
  local key="# ${(j: :)${(q)@}} $bin $mtime[1]" line= out tmp
  REPLY=$dir/$1.zsh

  # The cache is executed, so never trust one that other users can write to.
  local -a safe
  safe=($dir(N/U^IW) $REPLY(N.U^IW))
  if (( $#safe == 2 )); then
    IFS= read -r line < $REPLY
    [[ $line == "$key" ]] && return 0
  fi

  [[ -d $dir ]] || (umask 077; mkdir -p -- $dir) 2>/dev/null
  safe=($dir(N/U^IW))
  (( $#safe )) || return 1
  out="$("$@")" && [[ -n $out ]] || return 1
  # Write to a temporary file and rename it, as shells may start concurrently.
  tmp=$REPLY.$$
  (umask 077; print -r -- "$key"$'\n'"$out" > $tmp && command mv -f -- $tmp $REPLY) 2>/dev/null
}

# TIP: Add files you don't want in git to .gitignore
for config_file ($ZSH_EXT_BASE/lib/*.zsh) source $config_file

# load plugins
for plugin ($ZSH_EXT_BASE/plugins/*) {
  plugin_name=${plugin:t}
  # zsh-syntax-highlighting must be loaded last, so lib_after_plugin/ loads it
  [[ $plugin_name == zsh-syntax-highlighting ]] && continue
  if [ -f $plugin/$plugin_name.plugin.zsh ]; then
    source $plugin/$plugin_name.plugin.zsh
  fi
}

# add local_tools at the top of PATH
export PATH=/opt/local_tools:$PATH

if [ -d $HOME/.local/bin ]; then
  export PATH=$HOME/.local/bin:$PATH
fi

if [ -d $HOME/.local/share/zsh/site-functions ]; then
  fpath=($HOME/.local/share/zsh/site-functions $fpath)
fi

# run compinit after all fpath additions (lib, plugins, local site-functions),
# then replay the compdef calls collected by the stub above.
unfunction compdef
autoload -U compinit
# compinit -C skips the check for new completions and for insecure directories,
# so use it only if a full run within 24 hours saw the same fpath, dropped no
# insecure directory from it, and no fpath directory has changed since then.
# The stamp file records that fpath, and its mtime is the time of the full run.
_zcompdump=${ZDOTDIR:-$HOME}/.zcompdump
_comp_stamp=$_zcompdump.fpath
_comp_key="$ZSH_VERSION $fpath"
_comp_fresh=($_comp_stamp(N.mh-24))
# If the dump is newer than the stamp, something else has rewritten it.
if (( $#_comp_fresh )) && [[ -s $_zcompdump && ! $_zcompdump -nt $_comp_stamp \
   && "$(<$_comp_stamp)" == "$_comp_key" ]]; then
  for _dir in $fpath; do
    [[ $_dir -nt $_comp_stamp ]] && _comp_fresh=()
  done
else
  _comp_fresh=()
fi
if (( $#_comp_fresh )); then
  compinit -C -i
else
  compinit -i
  # leave the stamp empty if insecure directories were dropped from fpath
  [[ "$ZSH_VERSION $fpath" == "$_comp_key" ]] || _comp_key=
  { print -r -- "$_comp_key" >| $_comp_stamp } 2>/dev/null
fi
unset _zcompdump _comp_stamp _comp_key _comp_fresh _dir
for _cd in $_pending_compdefs; do eval "compdef $_cd"; done
unset _pending_compdefs _cd

# lib_after_plugin: loaded last, after compinit and all widget setup
for config_file ($ZSH_EXT_BASE/lib_after_plugin/*.zsh) source $config_file

# Remove duplicate entries from PATH/FPATH/MANPATH. The first occurrence
# wins, so command lookup order is unchanged. Do this at the end because
# `export PATH=...` (scalar assignment) does not honor the unique attribute.
typeset -gU path fpath manpath
