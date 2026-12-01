#!/usr/bin/env bash
# Create or update one envmgr profile per context listed in ~/.envmgr-contexts.
#
#   profiles.sh [--dry-run] [--file <path>]
#
# Each line of the file is: name|gcloud-config|credentials-path|kubeconfig-path
# (see contexts.example). The script checks the whole file before it changes
# anything, and it never deletes a profile or a variable.
# It has to stay compatible with bash 3.2, the version macOS ships.
set -euo pipefail

file="${HOME}/.envmgr-contexts"
dry_run=0

usage() {
  echo "usage: profiles.sh [--dry-run] [--file <path>]"
}

die() {
  echo "profiles.sh: $*" >&2
  exit 1
}

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) dry_run=1 ;;
    --file)
      [ $# -ge 2 ] || die "--file needs a path"
      file="$2"
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      usage >&2
      die "unknown argument: $1"
      ;;
  esac
  shift
done

[ -f "$file" ] || die "no contexts file at $file (copy contexts.example there and edit it)"

trim() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

# Expand a leading ~/ and require the result to be an absolute path to a file.
# Nothing else is expanded: the file's content is never evaluated.
resolve_file() {
  local path="$1" what="$2" where="$3"
  case "$path" in
    "~/"*) path="${HOME}/${path#??}" ;;
  esac
  case "$path" in
    /* | [A-Za-z]:/* | [A-Za-z]:\\*) ;;
    *) die "$where: the $what path must be absolute or start with ~/" ;;
  esac
  [ -f "$path" ] || die "$where: the $what file does not exist: $path"
  resolved="$path"
}

names=()
configs=()
credentials=()
kubeconfigs=()
seen=" "
number=0

while IFS= read -r line || [ -n "$line" ]; do
  number=$((number + 1))
  if [ "$number" -eq 1 ]; then
    line="${line#$'\xef\xbb\xbf'}"
  fi
  line="$(trim "${line%$'\r'}")"
  case "$line" in
    "" | "#"*) continue ;;
  esac
  where="$file line $number"

  separators="${line//[!|]/}"
  [ "${#separators}" -eq 3 ] || die "$where: expected 4 fields: name|gcloud-config|credentials-path|kubeconfig-path"
  IFS='|' read -r name config credential kubeconfig <<<"$line"
  name="$(trim "$name")"
  config="$(trim "$config")"
  credential="$(trim "$credential")"
  kubeconfig="$(trim "$kubeconfig")"
  if [ -z "$name" ] || [ -z "$config" ] || [ -z "$credential" ] || [ -z "$kubeconfig" ]; then
    die "$where: a field is empty; every context sets all three variables"
  fi

  [[ "$name" =~ ^[A-Za-z0-9][A-Za-z0-9_.-]{0,63}$ ]] || die "$where: not a valid profile name: $name"
  [[ "$config" =~ ^[a-z][-a-z0-9]*$ ]] || die "$where: not a valid gcloud configuration name: $config"
  lower="$(printf '%s' "$name" | tr '[:upper:]' '[:lower:]')"
  case "$seen" in
    *" $lower "*) die "$where: the context $name is listed twice" ;;
  esac
  seen="$seen$lower "

  resolve_file "$credential" "credentials" "$where"
  credential="$resolved"
  resolve_file "$kubeconfig" "kubeconfig" "$where"
  kubeconfig="$resolved"

  names+=("$name")
  configs+=("$config")
  credentials+=("$credential")
  kubeconfigs+=("$kubeconfig")
done <"$file"

[ "${#names[@]}" -gt 0 ] || die "no contexts in $file"

if [ "$dry_run" -eq 0 ]; then
  command -v envmgr >/dev/null 2>&1 || die "envmgr is not on PATH"
fi

set_variable() {
  if [ "$dry_run" -eq 1 ]; then
    printf 'envmgr set %q %q %q\n' "$1" "$2" "$3"
  else
    envmgr set "$1" "$2" "$3" || die "envmgr set failed for $2 in profile $1"
  fi
}

i=0
while [ "$i" -lt "${#names[@]}" ]; do
  set_variable "${names[$i]}" CLOUDSDK_ACTIVE_CONFIG_NAME "${configs[$i]}"
  set_variable "${names[$i]}" GOOGLE_APPLICATION_CREDENTIALS "${credentials[$i]}"
  set_variable "${names[$i]}" KUBECONFIG "${kubeconfigs[$i]}"
  i=$((i + 1))
done
