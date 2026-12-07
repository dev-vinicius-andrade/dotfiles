#! /bin/zsh
# dotup - fast-forward the dotfiles repo to the latest commit on origin/main.
# Works from any directory: uses $DOT_FILES_DIR (set by .zshrc) or ~/dotfiles.
# Refuses to merge when local changes would be overwritten instead of stashing
# behind your back; fix the working tree and run it again.

function dotup() {
  local repo="${DOT_FILES_DIR:-$HOME/dotfiles}"
  if [[ ! -d "$repo/.git" ]]; then
    print -u2 "dotup: no git repo at $repo"
    return 1
  fi
  git -C "$repo" fetch origin main || return 1
  local before after
  before="$(git -C "$repo" rev-parse --short HEAD)"
  if ! git -C "$repo" merge --ff-only origin/main; then
    print -u2 "dotup: cannot fast-forward - commit or stash local changes, then retry"
    return 1
  fi
  after="$(git -C "$repo" rev-parse --short HEAD)"
  if [[ "$before" == "$after" ]]; then
    print "dotup: already up to date ($after)"
  else
    print "dotup: updated $before -> $after"
    git -C "$repo" log --oneline -3
  fi
}
