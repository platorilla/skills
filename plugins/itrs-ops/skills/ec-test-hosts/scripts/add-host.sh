#!/usr/bin/env bash
# Add a host that exists, for example an EC2 instance, to a run.
# Usage: add-host.sh [--port 22] [--user NAME] [--key FILE] [--work-dir DIR] RUN NAME ADDRESS
# The host needs passwordless sudo. The scripts do not delete a host that you add here.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

port=22 user=$(id -un) key=- work=/opt/ec-test
while [[ ${1:-} == --* ]]; do
  case $1 in
    --port) port=$2 ;; --user) user=$2 ;; --key) key=$2 ;; --work-dir) work=$2 ;;
    *) die "unknown option $1" ;;
  esac
  shift 2
done
use_run "${1:-}"; name=${2:?name}; address=${3:?address}
[[ $name =~ ^[a-z][a-z0-9-]*$ ]] || die "NAME must start with a letter and have only a-z, 0-9, and '-'"
[[ $work =~ ^/[A-Za-z0-9/._-]+$ ]] || die "the work folder must be an absolute path without spaces"
[ "$key" = - ] || [ -f "$key" ] || die "no key file: $key"

mkdir -p "$RUN_DIR"; touch "$RUN_DIR/hosts.tsv"
grep -q "^$name	" "$RUN_DIR/hosts.tsv" && die "run '$RUN' already has the host '$name'"
line=$(printf '%s\t%s\t%s\t%s\t%s\t-\t-\t%s' "$name" "$address" "$port" "$user" "$key" "$work")
echo "$line" >>"$RUN_DIR/hosts.tsv"
if ! ssh_host "$name" 30 'sudo -n true && command -v curl tar >/dev/null' </dev/null; then
  grep -v "^$name	" "$RUN_DIR/hosts.tsv" >"$RUN_DIR/hosts.new" || true
  mv "$RUN_DIR/hosts.new" "$RUN_DIR/hosts.tsv"
  die "$name needs SSH, passwordless sudo, curl, and tar. The host is not in the run."
fi
echo "$name added"
