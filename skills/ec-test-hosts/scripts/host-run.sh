#!/usr/bin/env bash
# Run a short command on hosts. With one host, pass on its output and exit code.
# With more hosts, run in parallel, print one block for each host, and exit 1 if one fails.
# Usage: host-run.sh [--root] [--cluster] [--timeout 60] RUN HOSTS 'command'
#   --root     run as root, with $W as the work folder
#   --cluster  run as root, with kubectl and helm ready for the cluster
set -uo pipefail
source "$(dirname "$0")/lib.sh"

mode=user t=60
while [[ ${1:-} == --* ]]; do
  case $1 in
    --root) mode=root; shift ;; --cluster) mode=cluster; shift ;; --timeout) t=$2; shift 2 ;;
    *) die "unknown option $1" ;;
  esac
done
need_run "${1:-}"; hosts=$(expand_hosts "${2:?hosts}") || exit 2; cmd=${3:?command}

one() {
  case $mode in
    user) ssh_host "$1" "$t" "$cmd" </dev/null ;;
    root) root_host "$1" "$t" "$cmd" ;;
    cluster) root_host "$1" "$t" "$(cat "$EC_HOSTS_SCRIPTS/remote/env.sh")
$cmd" ;;
  esac
}

if [ "$(wc -l <<<"$hosts")" -eq 1 ]; then one "$hosts"; exit; fi

out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
for h in $hosts; do (one "$h" >"$out/$h" 2>&1; echo $? >"$out/$h.rc") & done; wait
bad=0
for h in $hosts; do
  rc=$(cat "$out/$h.rc"); [ "$rc" = 0 ] || bad=1
  echo "### $h (rc=$rc)"; cat "$out/$h"
done
exit $bad
