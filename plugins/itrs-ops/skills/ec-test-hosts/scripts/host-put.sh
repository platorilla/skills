#!/usr/bin/env bash
# Copy files into the work folder of hosts. Only root can read them there.
# Usage: host-put.sh RUN HOSTS FILE...
set -euo pipefail
source "$(dirname "$0")/lib.sh"

need_run "${1:-}"; hosts=$(expand_hosts "${2:?hosts}"); shift 2
[ $# -gt 0 ] || die "no files"
stage=$(mktemp -d); trap 'rm -rf "$stage"' EXIT
cp "$@" "$stage/"
for h in $hosts; do
  load_host "$h"
  COPYFILE_DISABLE=1 tar -C "$stage" -czf - . |
    ssh_host "$h" 120 "sudo mkdir -p $H_WORK && sudo tar -xzf - -C $H_WORK --no-same-owner 2>/dev/null"
done
