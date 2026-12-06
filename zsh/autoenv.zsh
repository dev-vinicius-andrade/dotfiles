#!/bin/zsh
# Auto-reload env files on change, in every open zsh.
#
# A running process's environment cannot be pushed to from outside; each shell
# must re-read the files itself. This hook does that cheaply: on every prompt
# it stats the tracked files (zstat, ~0.1ms) and only re-sources when an mtime
# changed. New terminals pick files up at startup as before; existing ones see
# the change on their next prompt.
#
# Tracked files (re-sourced in this order):
#   $DOT_FILES_DIR/secrets/env.sops.env   via load_sops_secrets (sops + tmpfs cache)
#   $SECRET_ENV_FILE                      legacy plaintext, sourced directly
#
# Disable per shell with: DOTFILES_NO_AUTOENV=1

if [[ -n "$DOTFILES_NO_AUTOENV" ]]; then
  return 0
fi

# The sops loader lives in zsh/secrets.zsh; both are sourced from .zshrc.
(( $+functions[load_sops_secrets] )) || source "$DOT_FILES_DIR/zsh/secrets.zsh"

typeset -gA _autoenv_mtime

_autoenv_check_file() {
  local f="$1" m
  m="$(zstat +mtime "$f" 2>/dev/null)" || return 0
  if [[ "${_autoenv_mtime[$f]:-}" != "$m" ]]; then
    _autoenv_mtime[$f]="$m"
    # First call happens during .zshrc startup; only notify on later changes.
    if (( _autoenv_started )); then
      print -P "%F{cyan}autoenv%f: reloaded ${f:t}"
    fi
    return 1  # changed
  fi
  return 0
}

_autoenv_reload() {
  local changed=0

  # sops secrets: the encrypted file is the source of truth; the loader itself
  # decides whether the tmpfs plaintext cache needs re-decrypting.
  if [[ -r "$SOPS_SECRETS_FILE" ]] && ! _autoenv_check_file "$SOPS_SECRETS_FILE"; then
    changed=1
  fi

  # Legacy plaintext env (sourced by .zshrc too).
  if [[ -n "$SECRET_ENV_FILE" && -r "$SECRET_ENV_FILE" ]] \
     && ! _autoenv_check_file "$SECRET_ENV_FILE"; then
    set -a
    source "$SECRET_ENV_FILE"
    set +a
    changed=1
  fi

  (( changed )) && load_sops_secrets
}

# Seed the mtimes without printing anything, then arm the prompt hook.
_autoenv_started=0
_autoenv_reload
_autoenv_started=1

autoload -Uz add-zsh-hook
add-zsh-hook precmd _autoenv_reload
