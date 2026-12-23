#!/usr/bin/env bash
# Create CMX VMs with a new SSH key, wait until they answer, and add them to a run.
# Usage: create-vms.sh [--version 22.04] [--ttl 24h] [--instance-type r1.2xlarge] [--disk 250] RUN ROLE COUNT "MODEL"
# COUNT 1 gives the host ROLE. A larger COUNT gives ROLE1, ROLE2, ... on one network.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

version=22.04 ttl=24h type=r1.2xlarge disk=250
while [[ ${1:-} == --* ]]; do
  case $1 in
    --version) version=$2 ;; --ttl) ttl=$2 ;; --instance-type) type=$2 ;; --disk) disk=$2 ;;
    *) die "unknown option $1" ;;
  esac
  shift 2
done
use_run "${1:-}"; role=${2:?role}; count=${3:?count}; model=${4:?model name}
[[ $role =~ ^[a-z][a-z0-9-]*$ ]] || die "ROLE must start with a letter and have only a-z, 0-9, and '-'"
[[ $count =~ ^[1-9]$ ]] || die "COUNT must be 1 to 9"

mkdir -p "$RUN_DIR/ssh"; touch "$RUN_DIR/hosts.tsv" "$RUN_DIR/vms.txt"
name=ec-test-$RUN-$role
grep -qE "^${role}[0-9]?	" "$RUN_DIR/hosts.tsv" && die "run '$RUN' already has the role '$role'"
key=$RUN_DIR/ssh/id
# The login user of the VM is the part of the key comment before "@".
[ -f "$key" ] || ssh-keygen -q -t ed25519 -C ectest@ec-test -N "" -f "$key"

vms() { replicated vm ls --output json; }
ids_of_role() { vms | jq -r --arg n "$name" '.[] | select(.name == $n) | .id' | sort; }

before=$(ids_of_role)
created=0
replicated vm create --distribution ubuntu --version "$version" --count "$count" \
  --instance-type "$type" --disk "$disk" --ttl "$ttl" --name "$name" \
  --ssh-public-key "$key.pub" --tag "createdBy=Claude $model" --tag "ecTestRun=$RUN" >&2 || created=$?
# Record the IDs also after an error, so that delete-vms.sh can find each VM.
ids=$(comm -13 <(echo "$before") <(ids_of_role))
[ -z "$ids" ] || echo "$ids" >>"$RUN_DIR/vms.txt"
[ "$created" = 0 ] || die "replicated vm create failed. VMs that exist: ${ids:-none}"
[ "$(grep -c . <<<"$ids")" = "$count" ] || die "expected $count new VMs, found: ${ids:-none}"

start=$SECONDS
while :; do
  json=$(vms)
  waiting=0
  for id in $ids; do
    status=$(jq -r --arg id "$id" '.[] | select(.id == $id) | .status' <<<"$json")
    case $status in
      running) ;;
      "" | queued | assigned | preparing | provisioning | creating) waiting=1 ;;
      *) die "VM $id has the status '$status'" ;;
    esac
  done
  [ $waiting = 0 ] && break
  [ $((SECONDS - start)) -lt 1200 ] || die "the VMs do not run after 20 minutes"
  pause 10
done

n=0
for id in $ids; do
  n=$((n + 1)); host=$role$n; [ "$count" = 1 ] && host=$role
  jq -r --arg id "$id" --arg h "$host" --arg k "$key" '.[] | select(.id == $id)
    | [$h, .direct_ssh_endpoint, (.direct_ssh_port | tostring), "ectest", $k, .id, .network_id, "/opt/ec-test"] | @tsv' \
    <<<"$json" >>"$RUN_DIR/hosts.tsv"
  for i in $(seq 1 20); do
    ssh_host "$host" 20 'sudo -n true' </dev/null 2>/dev/null && break
    [ "$i" -lt 20 ] || die "$host does not answer on SSH"
    pause 6
  done
  echo "$host $id"
done
