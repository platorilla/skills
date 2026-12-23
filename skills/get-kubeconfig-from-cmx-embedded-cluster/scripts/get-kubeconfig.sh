#!/bin/bash
# Usage: get-kubeconfig.sh <cmx-vm-name-or-id>
# Prints KUBECONFIG=<path> and FORWARDER_PID=<pid> on success.
set -euo pipefail

vm="${1:?Usage: get-kubeconfig.sh <cmx-vm-name-or-id>}"
# v2 and converted clusters use the first path. Fresh v3 clusters use the second path.
remote_paths="/var/lib/embedded-cluster/k0s/pki/admin.conf /var/lib/itrs-analytics/k0s/pki/admin.conf"

# 1. Get a working SSH endpoint. Report the first error line and stop on failure.
# Keep stderr apart: the CLI also prints its update notice there.
dir=$(mktemp -d)
if ! endpoint=$(replicated vm ssh-endpoint "$vm" 2>"$dir/endpoint.err"); then
  echo "ERROR: $(head -n 1 "$dir/endpoint.err")" >&2
  exit 1
fi

# 2. Split ssh://USER@HOST[:PORT] into SSH arguments.
target="${endpoint#ssh://}"
target="${target%%$'\n'*}"
ssh_port=22
if [[ "$target" == *:* ]]; then
  ssh_port="${target##*:}"
  target="${target%:*}"
fi
ssh_args=(-o StrictHostKeyChecking=accept-new -p "$ssh_port" "$target")

port_in_use() { lsof -nP -iTCP:"$1" -sTCP:LISTEN >/dev/null 2>&1; }

# 3. Save the kubeconfig to the temporary directory.
ssh "${ssh_args[@]}" "for f in $remote_paths; do sudo test -f \$f && exec sudo cat \$f; done; exit 44" >"$dir/admin.conf" || {
  rc=$?
  if [ $rc = 44 ]; then echo "ERROR: the VM has no cluster kubeconfig in: $remote_paths" >&2
  else echo "ERROR: SSH to the VM failed (exit $rc)" >&2; fi
  exit 1
}

# 4. Choose the local port: 6443 if free, else a random free port.
fwd_port=6443
while port_in_use "$fwd_port"; do
  fwd_port=$(( (RANDOM * 32768 + RANDOM) % 64512 + 1024 ))
done
sed "s/localhost:6443/localhost:$fwd_port/" "$dir/admin.conf" >"$dir/kubeconfig"

# 5. Start the forwarder in the background.
nohup ssh -N -o ExitOnForwardFailure=yes "${ssh_args[@]}" \
  -L "$fwd_port:localhost:6443" >"$dir/forwarder.log" 2>&1 &
pid=$!

# 6. Wait up to 15 seconds for the forwarder, then verify the cluster.
for _ in $(seq 15); do
  port_in_use "$fwd_port" && break
  kill -0 "$pid" 2>/dev/null || { cat "$dir/forwarder.log" >&2; exit 1; }
  sleep 1
done
KUBECONFIG="$dir/kubeconfig" kubectl cluster-info >&2

echo "KUBECONFIG=$dir/kubeconfig"
echo "FORWARDER_PID=$pid"
