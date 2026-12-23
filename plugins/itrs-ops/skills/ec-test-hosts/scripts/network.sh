#!/usr/bin/env bash
# Open or close the network of hosts, or check that it is closed.
# Usage: network.sh RUN HOSTS open|airgap|check
# CMX sets the policy for a full network, so "airgap" also closes the other VMs on it.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

need_run "${1:-}"; hosts=$(expand_hosts "${2:?hosts}"); action=${3:?open, airgap, or check}

if [ "$action" != check ]; then
  policy=$action; nets=''
  [ "$action" = open ] || [ "$action" = airgap ] || die "unknown action '$action'"
  for h in $hosts; do
    load_host "$h"
    [ "$H_NET" != - ] || die "$h is not a CMX VM. Close its network yourself, then run: network.sh $RUN $h check"
    case " $nets " in *" $H_NET "*) ;; *) nets="$nets $H_NET" ;; esac
  done
  for net in $nets; do replicated network update "$net" --policy "$policy" >/dev/null; done
  pause 8
  [ "$action" = airgap ] || { echo "network open"; exit 0; }
  hosts=$(for net in $nets; do awk -F'\t' -v n="$net" '$7 == n {print $1}' "$RUN_DIR/hosts.tsv"; done)
fi

bad=0
for h in $hosts; do
  # A failed SSH connection must not look like a closed network, so the host must print CLOSED.
  r=$(ssh_host "$h" 30 'if curl -s -m 6 -o /dev/null https://app.itrsgroup.com || curl -s -m 6 -o /dev/null https://1.1.1.1; then echo ONLINE; else echo CLOSED; fi' </dev/null) || r="no answer"
  echo "$h: $r"; [ "$r" = CLOSED ] || bad=1
done
exit $bad
