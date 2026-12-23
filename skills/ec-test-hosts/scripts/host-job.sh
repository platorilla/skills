#!/usr/bin/env bash
# Start a root job on one host. The job continues when the connection stops.
# Follow it with host-watch.sh. The job starts in the work folder, which is also in $W.
# Usage: host-job.sh RUN HOST JOB 'command'
set -euo pipefail
source "$(dirname "$0")/lib.sh"

need_run "${1:-}"; host=${2:?host}; job=${3:?job}; cmd=${4:?command}
[[ $job =~ ^[A-Za-z0-9._-]+$ ]] || die "JOB must have only letters, digits, '.', '_', and '-'"
load_host "$host"

root_file "$host" "jobs/$job.new" <<EOF
#!/bin/bash
export W=$H_WORK; cd "\$W" || exit 9
cat /proc/sys/kernel/random/boot_id >jobs/$job.boot
date +%s >jobs/$job.start
echo \$\$ >jobs/$job.pid
(
$cmd
) >jobs/$job.log 2>&1 </dev/null
rc=\$?
date +%s >jobs/$job.end
echo \$rc >jobs/$job.rc
EOF

# A result of an earlier job with this name must not look like the result of this job.
rm -f "$RUN_DIR/watch/$host-$job.seen"
root_host "$host" 60 'cd "$W/jobs" || exit 9; j='"$job"'
p=$(cat "$j.pid" 2>/dev/null)
if [ -n "$p" ] && { tr "\0" " " <"/proc/$p/cmdline"; } 2>/dev/null | grep -qF "jobs/$j.sh"; then
  echo "job $j is already running" >&2; exit 3
fi
rm -f "$j.rc" "$j.end" "$j.pid" "$j.log"; mv -f "$j.new" "$j.sh"; : >"$j.log"
setsid nohup bash "$W/jobs/$j.sh" >/dev/null 2>&1 </dev/null &
for i in 1 2 3 4 5 6 7 8 9 10; do [ -s "$j.pid" ] && { echo "started $j"; exit 0; }; sleep 0.5; done
echo "job $j did not start" >&2; exit 4'
