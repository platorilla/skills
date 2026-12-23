#!/usr/bin/env bash
# Delete the CMX VMs that create-vms.sh created for a run, and no other VM.
# Usage: delete-vms.sh [--list] RUN
set -euo pipefail
source "$(dirname "$0")/lib.sh"

list=0; [ "${1:-}" = --list ] && { list=1; shift; }
use_run "${1:-}"
[ -s "$RUN_DIR/vms.txt" ] || { echo "run '$RUN' has no VMs"; exit 0; }

left() {
  replicated vm ls --output json | jq -r --rawfile ids "$RUN_DIR/vms.txt" '
    ($ids | split("\n")) as $mine | .[] | select(.id as $i | $mine | index($i))
    | select(.status != "terminated" and .status != "deleted") | "\(.id) \(.name) \(.status)"'
}

now=$(left)
[ -n "$now" ] || { echo "no VM of run '$RUN' exists"; exit 0; }
echo "$now"
[ $list = 0 ] || exit 0
# shellcheck disable=SC2046 # one argument for each ID
replicated vm rm $(cut -d' ' -f1 <<<"$now")
for _ in 1 2 3 4 5 6; do now=$(left); [ -z "$now" ] && break; pause 5; done
[ -z "$now" ] || die "these VMs still exist: $now"
awk -F'\t' '$6 == "-"' "$RUN_DIR/hosts.tsv" >"$RUN_DIR/hosts.new"; mv "$RUN_DIR/hosts.new" "$RUN_DIR/hosts.tsv"
echo "deleted. The logs and snapshots stay in $RUN_DIR"
