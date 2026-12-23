#!/usr/bin/env bash
# Shared helpers for the ec-* skills. Source this file. Do not run it.
# Works with bash 3.2, the version on macOS.

export CI=true # the replicated CLI then prints no prompts
EC_APP=itrs-analytics
EC_HOME=${EC_TEST_HOME:-$HOME/.local/state/ec-test}
# shellcheck disable=SC2034 # callers read it
EC_HOSTS_SCRIPTS=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
EC_PAUSE=${EC_PAUSE:-1} # multiplies each wait. The tests set it to 0.
umask 077

die() { echo "ERROR: $*" >&2; exit 2; }
log() { echo "[$(date -u +%H:%M:%S)] $*"; }
pause() { sleep $(($1 * EC_PAUSE)); }

# Select a run. Its state is in $EC_HOME/<run>.
use_run() {
  [[ ${1:-} =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "RUN must have only a-z, 0-9, and '-': '${1:-}'"
  RUN=$1 RUN_DIR=$EC_HOME/$1
}

need_run() {
  use_run "${1:-}"
  [ -s "$RUN_DIR/hosts.tsv" ] || die "run '$RUN' has no hosts. Use create-vms.sh or add-host.sh first."
}

# hosts.tsv columns: name address port user key vm_id network_id work_dir. "-" means none.
load_host() {
  local line
  line=$(awk -F'\t' -v n="$1" '$1 == n' "$RUN_DIR/hosts.tsv")
  [ -n "$line" ] || die "run '$RUN' has no host '$1'. Hosts: $(cut -f1 "$RUN_DIR/hosts.tsv" | tr '\n' ' ')"
  # shellcheck disable=SC2034 # callers read these
  IFS=$'\t' read -r _ H_ADDR H_PORT H_USER H_KEY H_VM H_NET H_WORK <<<"$line"
}

# Print the host names of a list: "all", "a,b", or "a b".
expand_hosts() {
  local h
  if [ "$1" = all ]; then cut -f1 "$RUN_DIR/hosts.tsv"; return; fi
  for h in ${1//,/ }; do (load_host "$h") || exit 2; echo "$h"; done
}

# Run a command on a host as the login user. Passes stdin, output, and exit code.
# Usage: ssh_host NAME TIMEOUT_SECONDS 'command'
ssh_host() {
  local t=$2 cmd=$3 key=()
  load_host "$1"
  [ "$H_KEY" = - ] || key=(-i "$H_KEY" -o IdentitiesOnly=yes)
  mkdir -p "$RUN_DIR/ssh"
  # macOS has no timeout command, so perl sets the alarm.
  perl -e 'alarm shift; exec @ARGV' "$t" ssh ${key[@]+"${key[@]}"} \
    -o BatchMode=yes -o LogLevel=ERROR -o StrictHostKeyChecking=accept-new \
    -o UserKnownHostsFile="$RUN_DIR/ssh/known_hosts" \
    -o ConnectTimeout=12 -o ServerAliveInterval=15 \
    -p "$H_PORT" "$H_USER@$H_ADDR" "$cmd"
}

# Run a script on a host as root. $W is the work folder on the host.
# The script goes through stdin, so it needs no second level of quotes.
root_host() {
  local name=$1 t=$2 script=$3
  load_host "$name"
  printf 'W=%s\n%s\n' "$H_WORK" "$script" |
    ssh_host "$name" "$t" 's=$(cat); sudo bash -c "$s" </dev/null'
}

# Write stdin to a private file in the work folder. Usage: root_file NAME RELATIVE_PATH <content
root_file() {
  load_host "$1"
  ssh_host "$1" 120 "sudo sh -c 'umask 077; mkdir -p \"\$(dirname \"$H_WORK/$2\")\" && cat > \"$H_WORK/$2\"'"
}

# Hide the lines that contain a token or a password.
redact() {
  sed -E -e 's/.*(Bearer |pinnedpubkey).*/<command with a token: hidden>/' \
    -e 's/((password|token|secret)[=: ]+)[^ ]+/\1<hidden>/g'
}

# Print the test customer of a channel.
customer_of() {
  case $1 in
    wip) echo ITRS-Engineering-WIP ;;
    *) echo "ITRS-Engineering-$(tr '[:lower:]' '[:upper:]' <<<"${1:0:1}")${1:1}" ;;
  esac
}

# Print the license ID of a customer. Do not show it.
license_id() {
  replicated customer inspect --app "$EC_APP" --customer "$1" 2>/dev/null |
    awk '/LICENSE_ID/ {print $2; exit}'
}
