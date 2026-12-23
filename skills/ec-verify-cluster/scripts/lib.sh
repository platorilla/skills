#!/usr/bin/env bash
# Shared helpers for ec-verify-cluster. Source this file. Do not run it.
_here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
HOSTS=$_here/../../ec-test-hosts/scripts
[ -f "$HOSTS/lib.sh" ] || { echo "ERROR: the skill ec-test-hosts is not beside this skill" >&2; exit 2; }
# shellcheck source=/dev/null
source "$HOSTS/lib.sh"

# Run a file of scripts/remote on a host, after env.sh. Usage: remote_script HOST TIMEOUT FILE [VAR=value...]
remote_script() {
  local host=$1 t=$2 file=$3 vars=''
  shift 3
  for v in "$@"; do vars="$vars$(printf '%s=%q' "${v%%=*}" "${v#*=}")
"; done
  root_host "$host" "$t" "$vars$(cat "$HOSTS/remote/env.sh" "$_here/remote/$file")"
}

need_label() { [[ ${1:-} =~ ^[A-Za-z0-9._-]+$ ]] || die "LABEL must have only letters, digits, '.', '_', and '-'"; }
