#!/usr/bin/env bash
# Poll until every given VM id is running. Exit 1 on timeout or on a failed VM.
# Usage: wait-vms.sh VM_ID...
set -euo pipefail

timeout=${WAIT_TIMEOUT:-1200}
start=$SECONDS

while :; do
  json=$(replicated vm ls -o json)
  pending=0
  for id in "$@"; do
    status=$(jq -r --arg id "$id" '.[] | select(.id==$id) | .status' <<<"$json")
    case $status in
      running) ;;
      ""|queued|assigned|preparing|provisioning|creating) pending=1 ;;
      *) echo "VM $id has status: $status" >&2; exit 1 ;;
    esac
  done
  [ $pending -eq 0 ] && { echo "All VMs are running."; exit 0; }
  [ $((SECONDS - start)) -ge "$timeout" ] && { echo "Timeout." >&2; exit 1; }
  sleep 15
done
