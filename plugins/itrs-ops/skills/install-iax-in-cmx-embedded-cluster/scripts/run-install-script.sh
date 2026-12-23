#!/usr/bin/env bash
# Download and extract the IAX bundle on one VM.
# Usage: run-install-script.sh VM_ID CHANNEL [online|airgap] [VERSION|latest]
# URL forms:
#   latest:   .../CHANNEL
#   airgap:   .../CHANNEL?airgap=true
#   specific: .../CHANNEL/VERSION   (airgap: .../CHANNEL/VERSION?airgap=true)
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/lib.sh"

vm=${1:?vm id}; channel=${2:?channel}; mode=${3:-online}; version=${4:-latest}

# Title case: stable -> Stable, prv -> Prv. The customer of wip is ITRS-Engineering-WIP.
cap="$(tr '[:lower:]' '[:upper:]' <<<"${channel:0:1}")${channel:1}"
[ "$channel" = wip ] && cap=WIP
license=$(replicated customer inspect --app itrs-analytics \
  --customer "ITRS-Engineering-$cap" | grep LICENSE_ID | awk '{print $2}')
[ -n "$license" ] || { echo "No LICENSE_ID for ITRS-Engineering-$cap" >&2; exit 1; }

path="$channel"
[ "$version" = latest ] || path="$channel/$version"

query=""
[ "$mode" = airgap ] && query="?airgap=true"

url="https://app.itrsgroup.com/embedded/itrs-analytics/${path}${query}"
out="itrs-analytics-${channel}.tgz"

remote "$vm" "curl -f '${url}' -H 'Authorization: ${license}' -o ${out} && tar -xvzf ${out}"
