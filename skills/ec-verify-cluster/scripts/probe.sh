#!/usr/bin/env bash
# Measure the downtime of the web console, the sign-in page, and the Kubernetes API.
# Usage: probe.sh RUN HOSTS start WEB_HOST
#        probe.sh RUN HOSTS report [FROM_EPOCH] [TO_EPOCH]
#        probe.sh RUN HOSTS stop
# WEB_HOST is the host name of the web console in the IAX config. The probe continues after a reboot.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
here=$(cd "$(dirname "$0")" && pwd -P)

need_run "${1:-}"; hosts=$(expand_hosts "${2:?hosts}"); action=${3:?start, report, or stop}
first=$(head -1 <<<"$hosts"); csv=$RUN_DIR/probe-$first

case $action in
  start)
    web=${4:?web host}
    [[ $web =~ ^[A-Za-z0-9.-]+$ ]] || die "wrong host name: $web"
    # shellcheck disable=SC2016
    ips=$("$HOSTS/host-run.sh" --cluster "$RUN" "$first" \
      'kubectl get nodes -o jsonpath="{range .items[*]}{.status.addresses[?(@.type==\"InternalIP\")].address} {end}"')
    [[ $ips =~ ^[0-9a-f.:\ ]+$ ]] || die "cannot read the node addresses"
    for h in $hosts; do
      load_host "$h"
      "$HOSTS/host-put.sh" "$RUN" "$h" "$here/remote/probe.sh"
      root_host "$h" 60 "mkdir -p \"\$W/probe\"; cat >/etc/systemd/system/ec-test-probe.service <<U
[Unit]
Description=EC test downtime probe
After=network.target
[Service]
ExecStart=/bin/bash $H_WORK/probe.sh $H_WORK/probe/probe.csv $web $ips
Restart=always
RestartSec=2
[Install]
WantedBy=multi-user.target
U
systemctl daemon-reload && systemctl enable ec-test-probe 2>/dev/null; systemctl restart ec-test-probe
sleep 8; echo \"$h: \$(tail -1 \"\$W/probe/probe.csv\")\""
    done
    date +%s >"$RUN_DIR/probe-$first.start"
    echo "Columns: time, node, web console, sign-in, Kubernetes API. 200 or 302 is up." ;;
  report)
    from=${4:-$(cat "$RUN_DIR/probe-$first.start")}; to=${5:-$(date +%s)}
    mkdir -p "$csv"
    # shellcheck disable=SC2016
    for h in $hosts; do root_host "$h" 60 'cat "$W/probe/probe.csv"' >"$csv/$h.csv" || die "no probe data on $h"; done
    python3 -I "$here/outage.py" "$csv" "$from" "$to" ;;
  stop)
    "$HOSTS/host-run.sh" --root "$RUN" "$2" 'systemctl disable --now ec-test-probe 2>/dev/null; rm -f /etc/systemd/system/ec-test-probe.service; systemctl daemon-reload; echo stopped' ;;
  *) die "use start, report, or stop" ;;
esac
