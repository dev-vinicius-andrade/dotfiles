#! /bin/zsh
# Shortcuts for envmgr context profiles (see scripts/envmgr/).
# `envmgr use` only prints shell code; the current shell has to evaluate it.

# ep <context> switches this shell to a context; ep alone lists the profiles.
function ep() {
  if (( $# == 0 )); then
    envmgr list
    return
  fi
  if (( $# != 1 )) || [[ "$1" == -* ]]; then
    print -u2 "usage: ep [context]"
    return 2
  fi
  local code
  code="$(envmgr use "$1" --shell zsh)" || return
  eval "$code"
}

# epd puts back the values this shell had before ep.
function epd() {
  local code
  code="$(envmgr deactivate --shell zsh)" || return
  eval "$code"
}
