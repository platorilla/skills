#!/usr/bin/env bash
# Convert a cluster from v2 to v3, or upgrade it from v3 to v3. The installer command is the same.
# Usage: upgrade.sh [--no-workarounds] [--ignore-host-preflights] RUN HOSTS VERSION
#   HOSTS  first controller first, then each other host of the cluster
# Known failure: save the evidence, apply the workaround, and try again. Unknown failure: stop.
# Exit code: 0 done, 1 stopped on a failure, 2 wrong input
set -uo pipefail
source "$(dirname "$0")/lib.sh"

workarounds=1 flags=''
while [[ ${1:-} == --* ]]; do
  case $1 in
    --no-workarounds) workarounds=0 ;; --ignore-host-preflights) flags=$1 ;;
    *) die "unknown option $1" ;;
  esac
  shift
done
need_run "${1:-}"; split_hosts "${2:?hosts}"; version=${3:?version}
need_bundle "$FIRST" "$version"

stamp=$(date -u +%H%M%S); begin=$SECONDS nodes_done=0 kinds='' force=''
report=$RUN_DIR/workarounds-$stamp.txt; : >"$report"
add_flag() { case " $flags " in *" $1 "*) ;; *) flags="$flags $1" ;; esac; }
stop() {
  log "STOPPED after $((SECONDS - begin)) s: $*"
  [ -s "$report" ] && { echo "Workarounds before the stop:"; cat "$report"; }
  exit 1
}

# Name the failure from the log of a job. The order matters: the refusal repeats the text of the old error.
classify() {
  local t code
  t=$("$HOSTS/host-run.sh" --root "$RUN" "$FIRST" "cat \"\$W/jobs/$1.log\"")
  code=$("$HOSTS/host-run.sh" --root "$RUN" "$FIRST" "cat \"\$W/jobs/$1.rc\"")
  # A code above 128 means that a signal stopped the installer, for example 137 for kill -9.
  if [ "${code:-0}" -gt 128 ]; then echo installer-died
  elif grep -q 're-run with --force' <<<"$t"; then echo refused
  elif grep -q 'cannot change roleRef' <<<"$t"; then echo role-binding
  elif grep -qE 'load registry images.*unexpected status code 5' <<<"$t"; then echo registry-push
  elif grep -q 'upgrade seaweedfs' <<<"$t" && grep -q 'context deadline exceeded' <<<"$t"; then echo seaweedfs-timeout
  elif [ -n "$force" ] && grep -q '✗ Filesystem Write Latency' <<<"$t" && [ "$(grep -c '✗' <<<"$t")" = 1 ]; then echo disk-latency
  else echo unknown; fi
}

for attempt in 1 2 3 4 5 6 7 8; do
  name=up-$stamp-$attempt
  log "attempt $attempt, job $name: upgrade to $version $force $flags"
  job "$FIRST" "$name" "cd 'b/$version' && ./$EC_APP upgrade --license license.yaml --headless --yes $force $flags" || stop "the job did not start"

  rc=0
  if [ $nodes_done = 0 ] && [ -n "$OTHERS" ]; then
    # Only a conversion prints these commands. An upgrade from v3 does the other hosts itself.
    watch --until "$EC_APP node upgrade" "$FIRST" "$name" || rc=$?
    if [ $rc = 3 ]; then
      # Do not wait for a healthy cluster between two hosts. The pods on a v2 host cannot pull
      # the v3 images, so they become healthy only after the upgrade of that host.
      for h in $OTHERS; do
        node_step "$FIRST" "$name" "$h" || { save_evidence "$FIRST" "$name"; stop "node upgrade failed on $h"; }
      done
      nodes_done=1 rc=0
      watch "$FIRST" "$name" || rc=$?
    fi
  else
    watch "$FIRST" "$name" || rc=$?
  fi

  case $rc in
    0)
      h=$(health --wait 900 "$FIRST") || { save_evidence "$FIRST" "$name"; stop "upgraded, but not healthy: $h"; }
      log "DONE: $version after $((SECONDS - begin)) s and $attempt attempts, health $h"
      if [ -s "$report" ]; then echo "Workarounds:"; cat "$report"; else echo "Workarounds: none"; fi
      exit 0 ;;
    1) kind=$(classify "$name") ;;
    4 | 5) kind=installer-died ;; # The same command, without --force, continues the upgrade.
    *) save_evidence "$FIRST" "$name"; stop "the job has no result (watch code $rc). It can still run on $FIRST." ;;
  esac

  log "attempt $attempt failed: $kind"
  save_evidence "$FIRST" "$name"
  [ "$kind" != unknown ] || stop "unknown failure"
  [ $workarounds = 1 ] || stop "$kind, and --no-workarounds is set"
  [ "$(grep -o "$kind" <<<"$kinds" | wc -l)" -lt 2 ] || stop "$kind occurred three times"
  kinds="$kinds $kind"

  case $kind in
    installer-died) action="started the same command again"; force='' ;;
    refused) action="added --force"; force=--force ;;
    seaweedfs-timeout | registry-push) action="waited for a healthy cluster, then used --force"; force=--force ;;
    disk-latency) action="added --ignore-host-preflights"; add_flag --ignore-host-preflights ;;
    role-binding)
      # The chart creates the binding again.
      binding=$(grep -oE 'ClusterRoleBinding[^"]*"[a-z0-9.-]+"' "$RUN_DIR/evidence/$FIRST-$name.log" | tail -1 | cut -d'"' -f2)
      [[ $binding == *-rolebinding ]] || stop "the binding '$binding' is not a binding of the Replicated SDK"
      cluster "$FIRST" "kubectl get clusterrolebinding $binding -o yaml" >"$RUN_DIR/evidence/$binding.yaml" &&
        cluster "$FIRST" "kubectl delete clusterrolebinding $binding" || stop "cannot delete the binding $binding"
      action="deleted the cluster role binding $binding, then used --force"; force=--force ;;
  esac
  echo "- attempt $attempt, $kind: $action" >>"$report"
  h=$(health --wait 600 "$FIRST") || stop "not healthy before the next attempt: $h"
  pause 30
done
stop "too many attempts"
