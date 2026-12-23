#!/usr/bin/env bash
# Print the new log lines of a job until it ends. A second call continues where the first one stopped.
# Usage: host-watch.sh [--until REGEX] [--max 5400] [--stall 1500] RUN HOST JOB
# Exit code:
#   0 the job ended with 0      1 the job ended with an error  3 a line matches --until
#   4 the host restarted        5 the job died                 6 no new line for --stall seconds
#   7 --max seconds are over
set -uo pipefail
source "$(dirname "$0")/lib.sh"

until='' max=5400 stall=1500
while [[ ${1:-} == --* ]]; do
  case $1 in
    --until) until=$2 ;; --max) max=$2 ;; --stall) stall=$2 ;;
    *) die "unknown option $1" ;;
  esac
  shift 2
done
need_run "${1:-}"; host=${2:?host}; job=${3:?job}
(load_host "$host") || exit 2
mkdir -p "$RUN_DIR/watch"; mark=$RUN_DIR/watch/$host-$job.seen
seen=$(cat "$mark" 2>/dev/null || echo 0)
start=$SECONDS last=$SECONDS dead=0

while :; do
  [ $((SECONDS - start)) -lt "$max" ] || { echo "TIME LIMIT: $max seconds"; exit 7; }
  [ $((SECONDS - last)) -lt "$stall" ] || { echo "STALLED: no new line for $stall seconds"; exit 6; }
  out=$(root_host "$host" 30 'cd "$W/jobs" || exit 9; j='"$job"'; seen='"$seen"'
rc=$(cat "$j.rc" 2>/dev/null); echo "RC=$rc"
[ "$(cat "$j.boot")" = "$(cat /proc/sys/kernel/random/boot_id)" ] && echo BOOT=same || echo BOOT=other
p=$(cat "$j.pid" 2>/dev/null)
[ -n "$p" ] && tr "\0" " " <"/proc/$p/cmdline" 2>/dev/null | grep -qF "jobs/$j.sh" && echo ALIVE=1 || echo ALIVE=0
if [ -n "$rc" ]; then n=$(awk "END {print NR}" "$j.log"); else n=$(wc -l <"$j.log"); fi
echo "LINES=$n"; [ "$n" -gt "$seen" ] && sed -n "$((seen + 1)),${n}p" "$j.log"; exit 0' 2>/dev/null) || { pause 5; continue; }

  { read -r rc; read -r boot; read -r alive; read -r lines; } <<<"$out"
  rc=${rc#RC=} lines=${lines#LINES=}
  if [ "$lines" -gt "$seen" ]; then
    new=$(tail -n +5 <<<"$out")
    grep -vE '^[[:space:]]*$|MB transferred' <<<"$new" | redact | cut -c1-400 | sed "s/^/[$((SECONDS - start))s] /"
    seen=$lines last=$SECONDS; echo "$seen" >"$mark"
    [ -n "$until" ] && grep -qE -e "$until" <<<"$new" && exit 3
  fi
  if [ -n "$rc" ]; then echo "JOB ENDED rc=$rc"; [ "$rc" = 0 ]; exit; fi
  [ "$boot" = BOOT=same ] || { echo "HOST RESTARTED"; exit 4; }
  if [ "$alive" = ALIVE=0 ]; then dead=$((dead + 1)); else dead=0; fi
  [ $dead -lt 3 ] || { echo "JOB DIED without an exit code"; exit 5; }
  pause 6
done
