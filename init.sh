export ZSH_EXT_BASE=$HOME/.zsh.d

export LANGUAGE=en

# Defer compdef calls made during lib/plugin loading until after compinit.
# Plugins may both add to $fpath and call compdef; this stub lets compinit
# run last (after every fpath addition) regardless of load order.
typeset -ga _pending_compdefs
compdef() { _pending_compdefs+=("${(j: :)${(q)@}}") }

# Resolve the default MANPATH once here; lib/ and plugins/ only prepend to it.
export MANPATH="$(manpath -q)"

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
