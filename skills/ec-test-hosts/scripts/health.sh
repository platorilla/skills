#!/usr/bin/env bash
# Print the health of a cluster, or wait until all nodes and pods are ready.
# Usage: health.sh [--wait SECONDS] RUN HOST
# Output: "readyNodes/nodes podsNotReady". Exit 1 when a node or a pod is not ready.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

wait=0; [ "${1:-}" = --wait ] && { wait=$2; shift 2; }
need_run "${1:-}"; host=${2:?host}
script="$(cat "$EC_HOSTS_SCRIPTS/remote/env.sh" "$EC_HOSTS_SCRIPTS/remote/health.sh")"
start=$SECONDS
while :; do
  h=$(root_host "$host" 40 "$script" 2>&1) || h="no answer: $h"
  if [[ $h =~ ^([1-9][0-9]*)/([0-9]+)\ 0$ ]] && [ "${BASH_REMATCH[1]}" = "${BASH_REMATCH[2]}" ]; then echo "$h"; exit 0; fi
  [ $((SECONDS - start)) -lt "$wait" ] || { echo "$h"; exit 1; }
  pause 8
done
