#!/usr/bin/env bash
# Shared helpers. Source this file. Do not run it.

# Print an ssh argument list for a VM. Pass the VM id. A name fails when VMs share it.
# Rewrites ssh://USER@IP:PORT to "USER@IP -p PORT" when needed.
ssh_target() {
  local ep
  ep=$(replicated vm ssh-endpoint "$1")
  if [[ $ep == ssh://* ]]; then
    ep=${ep#ssh://}
    echo "${ep%%:*} -p ${ep##*:}"
  else
    echo "$ep"
  fi
}

# Run a command on a VM. Usage: remote VM 'command'
remote() {
  local vm=$1; shift
  # shellcheck disable=SC2046
  ssh $(ssh_target "$vm") -o StrictHostKeyChecking=accept-new "$@"
}
