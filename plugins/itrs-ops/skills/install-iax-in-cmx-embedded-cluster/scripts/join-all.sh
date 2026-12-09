#!/usr/bin/env bash
# Install the bundle on every VM except the first, then run the join command.
# The first VM already has the bundle and is the controller.
# The VMs run in parallel. Each VM writes to its own log. Set VERBOSE=1 to print
# the log of every VM. By default only the logs of failed VMs are printed.
# Usage: join-all.sh CHANNEL MODE VERSION "sudo ./itrs-analytics join IP:30000 TOKEN" VM_ID_1 VM_ID_2...
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/lib.sh"

channel=$1; mode=$2; version=$3; join=$4; shift 4

logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT

pids=()
for vm in "$@"; do
  (
    "$here/run-install-script.sh" "$vm" "$channel" "$mode" "$version"
    remote "$vm" "$join"
  ) >"$logs/$vm.log" 2>&1 &
  pids+=($!)
done

rc=0
i=0
for vm in "$@"; do
  if wait "${pids[$i]}"; then
    echo "== $vm: ok"
    [ "${VERBOSE:-0}" = 1 ] && cat "$logs/$vm.log"
  else
    echo "== $vm: FAILED"
    cat "$logs/$vm.log"
    rc=1
  fi
  i=$((i + 1))
done
exit $rc
