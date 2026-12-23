#!/usr/bin/env bash
# Shared helpers for ec-run-lifecycle. Source this file. Do not run it.
_here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
HOSTS=$_here/../../ec-test-hosts/scripts
[ -f "$HOSTS/lib.sh" ] || { echo "ERROR: the skill ec-test-hosts is not beside this skill" >&2; exit 2; }
# shellcheck source=/dev/null
source "$HOSTS/lib.sh"

job() { "$HOSTS/host-job.sh" "$RUN" "$@"; }
watch() { local o=(); while [[ $1 == --* ]]; do o+=("$1" "$2"); shift 2; done; "$HOSTS/host-watch.sh" ${o[@]+"${o[@]}"} "$RUN" "$@"; }
health() { local o=(); [ "$1" = --wait ] && { o=(--wait "$2"); shift 2; }; "$HOSTS/health.sh" ${o[@]+"${o[@]}"} "$RUN" "$1"; }
cluster() { "$HOSTS/host-run.sh" --cluster --timeout "${3:-60}" "$RUN" "$1" "$2"; }

# Set FIRST and OTHERS from a host list. The first host is the first controller.
# shellcheck disable=SC2034 # callers read these
split_hosts() {
  local all
  all=$(expand_hosts "$1") || exit 2
  FIRST=$(head -1 <<<"$all"); OTHERS=$(tail -n +2 <<<"$all" | tr '\n' ' ')
  COUNT=$(wc -l <<<"$all" | tr -d ' ')
  [ "$COUNT" -ne 2 ] || die "use one controller, or three or more. Two controllers have no quorum."
}

# Stop if the bundle is not on the host. Usage: need_bundle HOST VERSION
need_bundle() {
  "$HOSTS/host-run.sh" --root "$RUN" "$1" "test -x \"\$W/b/$2/$EC_APP\" && test -f \"\$W/b/$2/license.yaml\"" ||
    die "$1 has no bundle $2. Run fetch-bundle.sh first."
}

# Create the console password once for each run, and print it. Do not show it.
console_password() {
  [ -s "$RUN_DIR/console-password" ] || openssl rand -hex 12 >"$RUN_DIR/console-password"
  cat "$RUN_DIR/console-password"
}

# Save the log of a job and the cluster state. Usage: save_evidence HOST JOB
save_evidence() {
  local d=$RUN_DIR/evidence; mkdir -p "$d"
  "$HOSTS/host-run.sh" --root "$RUN" "$1" "cat \"\$W/jobs/$2.log\"" 2>/dev/null | redact >"$d/$1-$2.log"
  cluster "$1" 'date -u; kubectl get nodes -o wide; kubectl get pods -A -o wide | awk "NR == 1 || !/Completed/"
helm list -A; kubectl get events -A --field-selector type=Warning --sort-by .lastTimestamp | tail -60' >"$d/$1-$2.state.txt" 2>&1
  log "evidence: $d/$1-$2.log and .state.txt"
}

# The v3 installer prints commands for each other host: curl a bundle, extract it, run "node join" or
# "node upgrade". Run them on one host. Usage: node_step FIRST JOB NODE
node_step() {
  local first=$1 from=$2 node=$3 text curl file action
  text=$("$HOSTS/host-run.sh" --root "$RUN" "$first" "cat \"\$W/jobs/$from.log\"") || return 1
  # The installer refreshes the token in the command, so the last one is the valid one.
  curl=$(grep -E '^[[:space:]]*curl -f' <<<"$text" | tail -1 | sed 's/^[[:space:]]*//')
  file=$(sed -E 's/.* -o ([^ ]+).*/\1/' <<<"$curl")
  action=$(grep -oE "\./$EC_APP node (join|upgrade)" <<<"$text" | tail -1 | awk '{print $NF}')
  # This text runs as root on the node, so accept only the known form.
  if [[ ! $file =~ ^[A-Za-z0-9._-]+$ || -z $action || $curl == *[\;\|\&\$\`\<\>]* ]]; then
    log "cannot read the commands for the other hosts from the log of $from"; return 1
  fi
  log "$node: node $action"
  job "$node" "node-$action" "rm -rf node && mkdir node && cd node || exit 9
$curl -sS || exit 11
tar -xzf $file && rm -f $file || exit 12
./$EC_APP node $action" >/dev/null && watch --max 2400 "$node" "node-$action"
}

# Wait until the KOTS console reports that IAX is ready. Usage: wait_app_v2 HOST MAX_SECONDS
wait_app_v2() {
  local start=$SECONDS state='' old=''
  while [ $((SECONDS - start)) -lt "$2" ]; do
    state=$(cluster "$1" 'p=$(kubectl get pods -n kotsadm -l app=kotsadm -o name | head -1)
kubectl exec -n kotsadm "$p" -c kotsadm -- kots get apps -n kotsadm -o json 2>/dev/null' 2>/dev/null | jq -r '.[0].state // empty' 2>/dev/null)
    [ "$state" = "$old" ] || log "IAX state: ${state:-unknown}"; old=$state
    [ "$state" = ready ] && return 0
    pause 10
  done
  return 1
}
