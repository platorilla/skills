#!/usr/bin/env bash
# Download and extract an IAX bundle on one host, into b/VERSION in the work folder.
# With --airgap, get the air gap bundle. On a CMX VM, also open the network for the download only.
# Usage: fetch-bundle.sh [--airgap] [--customer NAME] RUN HOST CHANNEL VERSION
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd -P)
source "$here/lib.sh"

airgap=0 customer=''
while [[ ${1:-} == --* ]]; do
  case $1 in
    --airgap) airgap=1; shift ;; --customer) customer=$2; shift 2 ;;
    *) die "unknown option $1" ;;
  esac
done
need_run "${1:-}"; host=${2:?host}; channel=${3:?channel}; version=${4:?version}
[[ $channel$version =~ ^[A-Za-z0-9.+_-]+$ ]] || die "wrong channel or version"
load_host "$host"
customer=${customer:-$(customer_of "$channel")}
license=$(license_id "$customer")
[ -n "$license" ] || die "no license ID for the customer '$customer'"

url=https://app.itrsgroup.com/embedded/$EC_APP/$channel/$version
if [ $airgap = 1 ]; then
  url="$url?airgap=true"
  if [ "$H_NET" != - ]; then
    rc=0; trap 'rc=$?; "$here/network.sh" "$RUN" "$host" airgap || { echo "ERROR: the network is not closed" >&2; rc=3; }; exit $rc' EXIT
    "$here/network.sh" "$RUN" "$host" open
  fi
fi

job=fetch-${version//+/_}
printf 'Authorization: %s\n' "$license" | root_file "$host" "b/$job.auth"
"$here/host-job.sh" "$RUN" "$host" "$job" "mkdir -p 'b/$version' && cd 'b/$version' || exit 9
curl -sS -f --retry 5 -H @../$job.auth -o bundle.tgz '$url'; rc=\$?
rm -f ../$job.auth
[ \$rc = 0 ] || exit \$rc
tar -xzf bundle.tgz && rm -f bundle.tgz && du -sh . && test -x $EC_APP && test -f license.yaml"
"$here/host-watch.sh" --max 3600 "$RUN" "$host" "$job"
