#!/usr/bin/env bash
# Arm a failure: when a line appears in the log of a job on a host, kill the installer or cut the power.
# Arm it before you start the job. It ignores the logs that exist now.
# Usage: inject.sh RUN HOST kill|power-cut JOB_PREFIX 'extended regex'
# Example: inject.sh myrun a1 kill up- 'Removed v2 service file'
set -euo pipefail
source "$(dirname "$0")/lib.sh"

need_run "${1:-}"; host=${2:?host}; kind=${3:?kill or power-cut}; prefix=${4:?job prefix}; pattern=${5:?pattern}
[[ $prefix =~ ^[A-Za-z0-9._-]+$ ]] || die "wrong job prefix"
# shellcheck disable=SC2016 # these run on the host
case $kind in
  kill) act='pkill -9 -f "/itrs-analytics (install|upgrade|node) "; exit 0' ;;
  power-cut) act='sync jobs/injected.txt; reboot -ff' ;;
  *) die "use kill or power-cut" ;;
esac
printf '%s' "$pattern" | root_file "$host" jobs/inject.pattern
job "$host" inject "touch jobs/inject.armed; sleep 1
for i in \$(seq 1 72000); do
  for f in \$(find jobs -name '$prefix*.log' -newer jobs/inject.armed); do
    if grep -qE -f jobs/inject.pattern \"\$f\"; then
      echo \"$kind at \$(date -u +%H:%M:%S), \$f: \$(tail -1 \"\$f\" | cut -c1-200)\" | tee jobs/injected.txt
      $act
    fi
  done
  sleep 0.05
done
echo 'the pattern did not appear'; exit 1"
echo "Armed. The result is in jobs/injected.txt in the work folder of $host."
