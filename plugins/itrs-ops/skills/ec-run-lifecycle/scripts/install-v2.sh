#!/usr/bin/env bash
# Install a fresh Embedded Cluster v2 with IAX. Joins the other hosts as controllers.
# Usage: install-v2.sh [--airgap] [--data-dir DIR] [--ignore-host-preflights] RUN HOSTS VERSION CONFIG
#   HOSTS   first controller first, for example "a1,a2,a3"
#   CONFIG  local ConfigValues file for this IAX version
set -euo pipefail
source "$(dirname "$0")/lib.sh"

airgap='' data='' ignore=''
while [[ ${1:-} == --* ]]; do
  case $1 in
    --airgap) airgap="--airgap-bundle $EC_APP.airgap"; shift ;;
    --data-dir) data=$2; shift 2 ;;
    --ignore-host-preflights) ignore=$1; shift ;;
    *) die "unknown option $1" ;;
  esac
done
need_run "${1:-}"; split_hosts "${2:?hosts}"; version=${3:?version}; config=${4:?config file}
[ -f "$config" ] || die "no config file: $config"
[[ $data =~ ^(/[A-Za-z0-9/._-]+)?$ ]] || die "--data-dir must be an absolute path without spaces"
need_bundle "$FIRST" "$version"
[ -z "$airgap" ] || "$HOSTS/network.sh" "$RUN" "${2}" check || die "the network is not closed. Run network.sh $RUN $FIRST airgap."

for h in $FIRST $OTHERS; do printf '%s' "$data" | root_file "$h" data-dir; done
root_file "$FIRST" config-values <"$config"

log "install v2 $version on $FIRST"
job "$FIRST" v2-install "cd 'b/$version' && ./$EC_APP install --license license.yaml $airgap $ignore ${data:+--data-dir $data} --yes --admin-console-password $(console_password)" >/dev/null
watch --max 2400 "$FIRST" v2-install || { save_evidence "$FIRST" v2-install; die "the installation failed"; }

if [ -n "$OTHERS" ]; then
  # The output has several lines: curl the binary, extract it, then "sudo ./itrs-analytics join IP:PORT TOKEN".
  join=$("$HOSTS/host-run.sh" --root "$RUN" "$FIRST" "cd \"\$W/b/$version\" && ./$EC_APP join print-command" | tr -d '\r') || die "no join command"
  [[ $join == *" join "* ]] || die "the join command has an unknown form"
  for h in $OTHERS; do
    log "join $h"
    job "$h" v2-join "rm -rf join && mkdir join && cd join || exit 9
$join --yes $ignore" >/dev/null
    # The third controller also turns on high availability, which takes about 10 minutes.
    watch --max 2400 "$h" v2-join || { save_evidence "$FIRST" v2-install; die "the join of $h failed"; }
  done
fi

log "deploy IAX"
job "$FIRST" v2-deploy "$(cat "$HOSTS/remote/env.sh")
p=\$(kubectl get pods -n kotsadm -l app=kotsadm -o name | head -1)
kubectl exec -i -n kotsadm \"\$p\" -c kotsadm -- sh -c 'cat > /tmp/config-values' <\"\$W/config-values\" || exit 1
kubectl exec -n kotsadm \"\$p\" -c kotsadm -- kots set config $EC_APP -n kotsadm --config-file /tmp/config-values --merge --deploy" >/dev/null
watch --max 600 "$FIRST" v2-deploy || { save_evidence "$FIRST" v2-deploy; die "the deployment failed"; }
wait_app_v2 "$FIRST" 3000 || { save_evidence "$FIRST" v2-deploy; die "IAX is not ready"; }
h=$(health --wait 600 "$FIRST") || { save_evidence "$FIRST" v2-deploy; die "not healthy: $h"; }
log "DONE: v2 $version on $COUNT hosts, health $h"
