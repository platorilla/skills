#!/usr/bin/env bash
# Write marker data into each IAX data store, or check that it is unchanged.
# Usage: markers.sh RUN HOST write|check     (HOST is a controller)
# "write" saves the result in the run folder. "check" compares with it, and exits 1 on a difference.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

need_run "${1:-}"; host=${2:?host}; action=${3:?write or check}
saved=$RUN_DIR/markers-$host.txt
case $action in
  write)
    [ ! -e "$saved" ] || die "the markers of $host exist: $saved"
    remote_script "$host" 300 marker.sh ACTION=write >"$saved.part" 2>"$saved.log" || die "cannot write the markers. Read $saved.log"
    grep -q '^postgres: 1000 md5' "$saved.part" && grep -qE '^kafka: ec-test-marker:' "$saved.part" &&
      [ "$(grep -cE '^ch[a-z]+-[0-9]+: 1000 sum' "$saved.part")" = "$(grep -cE '^ch[a-z]+-[0-9]+:' "$saved.part")" ] &&
      grep -qx 'etcd: marker' "$saved.part" && grep -qx 'configmap: marker' "$saved.part" ||
      { cat "$saved.part"; die "a marker is not complete. Read $saved.log"; }
    mv "$saved.part" "$saved"; cat "$saved" ;;
  check)
    [ -s "$saved" ] || die "no markers for $host. Use 'write' before the change."
    now=$(remote_script "$host" 180 marker.sh ACTION=read) || die "cannot read the markers"
    if diff "$saved" - <<<"$now"; then echo "RESULT: $(wc -l <"$saved" | tr -d ' ') of $(wc -l <"$saved" | tr -d ' ') markers unchanged"
    else echo "RESULT: markers CHANGED (< before, > now)"; exit 1; fi ;;
  *) die "use write or check" ;;
esac
