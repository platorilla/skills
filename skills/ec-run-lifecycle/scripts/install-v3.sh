#!/usr/bin/env bash
# Install a fresh Embedded Cluster v3 with IAX, headless. Joins the other hosts as controllers.
# Usage: install-v3.sh [--airgap] [--data-dir DIR] [--ignore-host-preflights] RUN HOSTS VERSION CONFIG
#   HOSTS   first controller first, for example "a1,a2,a3"
#   CONFIG  local ConfigValues file for this IAX version
# v3 adds the application name to --data-dir: /mnt/data becomes /mnt/data/itrs-analytics.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

airgap='' data='' ignore=''
while [[ ${1:-} == --* ]]; do
  case $1 in
    --airgap | --ignore-host-preflights) if [ "$1" = --airgap ]; then airgap=$1; else ignore=$1; fi; shift ;;
    --data-dir) data=$2; shift 2 ;;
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
nodes=''; [ "$COUNT" = 1 ] || nodes="--node '{\"count\":$COUNT,\"roles\":[\"controller\"]}'"

log "install v3 $version on $FIRST"
job "$FIRST" v3-install "cd 'b/$version' && ./$EC_APP install --license license.yaml $airgap $ignore ${data:+--data-dir $data} $nodes --headless --yes --config-values \"\$W/config-values\" --installer-password $(console_password)" >/dev/null

if [ -n "$OTHERS" ]; then
  rc=0; watch --until "$EC_APP node join" --max 2400 "$FIRST" v3-install || rc=$?
  [ $rc = 3 ] || { save_evidence "$FIRST" v3-install; die "the installer did not print the join commands"; }
  for h in $OTHERS; do
    node_step "$FIRST" v3-install "$h" || { save_evidence "$FIRST" v3-install; die "the join of $h failed"; }
  done
fi
watch --max 5400 "$FIRST" v3-install || { save_evidence "$FIRST" v3-install; die "the installation failed"; }
h=$(health --wait 900 "$FIRST") || { save_evidence "$FIRST" v3-install; die "not healthy: $h"; }
log "DONE: v3 $version on $COUNT hosts, health $h"
