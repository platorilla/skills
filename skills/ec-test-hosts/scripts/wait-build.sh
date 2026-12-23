#!/usr/bin/env bash
# Wait until the air gap bundle of a release is built.
# Usage: wait-build.sh CHANNEL VERSION [MAX_SECONDS]
set -euo pipefail
source "$(dirname "$0")/lib.sh"

channel=${1:?channel slug}; version=${2:?version}; max=${3:-3600}
ids=$(replicated api get /v3/apps 2>/dev/null | jq -r --arg a "$EC_APP" --arg c "$channel" '
  (.apps // .)[] | (.app // .) | select(.slug == $a) | .id as $app
  | .channels[] | select((.channelSlug // .slug) == $c) | "\($app) \(.id)"')
[ -n "$ids" ] || die "$EC_APP has no channel '$channel'"
read -r app chan <<<"$ids"

start=$SECONDS
while :; do
  status=$(replicated api get "/v3/app/$app/channel/$chan/releases?pageSize=20" 2>/dev/null |
    jq -r --arg v "$version" '[.releases[] | select(.semver == $v)][0] // empty | "\(.airgapBuildStatus) \(.airgapBuildError // "")"')
  case $status in
    "") die "channel '$channel' has no release '$version' in its last 20 releases" ;;
    built*) echo "built"; exit 0 ;;
    failed* | error*) die "the build failed: $status" ;;
  esac
  [ $((SECONDS - start)) -lt "$max" ] || die "not built after $max seconds: $status"
  pause 20
done
