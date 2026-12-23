#!/usr/bin/env bash
# Record the state of a cluster that a conversion or an upgrade must keep.
# Usage: snapshot.sh RUN HOST LABEL     (HOST is a controller)
# The snapshot is in snap/LABEL of the run folder. Values that look secret are hidden.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

need_run "${1:-}"; host=${2:?host}; label=${3:?label}; need_label "$label"
O=$RUN_DIR/snap/$label
[ ! -e "$O" ] || die "the snapshot '$label' exists. Use another label."
raw=$(mktemp -d); trap 'rm -rf "$raw"' EXIT
remote_script "$host" 180 collect.sh >"$raw/raw.tgz" || die "cannot read the cluster state from $host"
mkdir "$raw/x"; tar -xzf "$raw/raw.tgz" -C "$raw/x"
mkdir -p "$O.part"; cd "$raw/x"

jq -S '[.items[] | {name: .metadata.name, labels: .metadata.labels, taints: (.spec.taints // []),
  kubelet: .status.nodeInfo.kubeletVersion, runtime: .status.nodeInfo.containerRuntimeVersion,
  ready: ([.status.conditions[] | select(.type == "Ready")][0].status)}]' nodes.json >"$O.part/nodes.json"
for f in kubelet-*.json; do
  n=${f#kubelet-}
  jq --arg n "${n%.json}" '{node: $n} + (.kubeletconfig | {shutdownGracePeriod, shutdownGracePeriodCriticalPods,
    podLogsDir, maxPods, cgroupDriver, failCgroupV1, containerLogMaxSize})' "$f"
done | jq -S -s . >"$O.part/kubelet.json"
jq -S '[.items[] | select(.metadata.name | startswith("worker-config")) | {name: .metadata.name, data}]' configmaps.json >"$O.part/worker-profiles.json"
jq -S '[.items[] | {name: .metadata.name, uid: .metadata.uid}]' namespaces.json >"$O.part/namespaces.json"
# An ephemeral volume belongs to a pod. Each upgrade replaces it, so mark it.
jq -S '[.items[] | {ns: .metadata.namespace, name: .metadata.name, uid: .metadata.uid, pv: .spec.volumeName,
  size: .status.capacity.storage, sc: .spec.storageClassName, phase: .status.phase,
  ephemeral: ([.metadata.ownerReferences[]? | select(.kind == "Pod")] | length > 0)}] | sort_by(.ns, .name)' pvc.json >"$O.part/pvc.json"
jq -S '[.items[] | {name: .metadata.name, uid: .metadata.uid, phase: .status.phase,
  claim: "\(.spec.claimRef.namespace)/\(.spec.claimRef.name)", path: (.spec.local.path // ""),
  reclaim: .spec.persistentVolumeReclaimPolicy}] | sort_by(.name)' pv.json >"$O.part/pv.json"
jq -S '[.items[] | {ns: .metadata.namespace, name: .metadata.name, phase: .status.phase,
  ready: ([.status.containerStatuses[]?.ready] | all), restarts: ([.status.containerStatuses[]?.restartCount] | add),
  images: [.spec.containers[].image],
  resources: [.spec.containers[] | {name, resources: (.resources | {requests, limits})}],
  waiting: [(.status.containerStatuses, .status.initContainerStatuses)[]? | .state.waiting.reason // empty]}]' pods.json >"$O.part/pods.json"
jq -R -S -n '[inputs | [splits(" +")] | {ns: .[0], name: .[1], rev: (.[2] | tonumber), status: .[3]}]
  | group_by([.ns, .name]) | map(max_by(.rev))' helm.txt >"$O.part/helm.json"
for f in values/*.json; do
  [ -s "$f" ] || continue
  r=${f#values/}
  jq -r --arg r "${r%.json}" '. // {} | paths(scalars) as $p | ($p | map(tostring) | join(".")) as $k
    | if ($k | test("password|secret|token|license|dockerconf|credential|privatekey|\\.key$|\\.crt$|cert"; "i"))
      then "\($r) \($k)=<hidden>" else "\($r) \($k)=\(getpath($p) | tostring | gsub("\n"; "\\n"))" end' "$f"
done | sort >"$O.part/helm-values.txt"
cp node-port-range.txt cgroup.txt data-dir.txt "$O.part/"
mv "$O.part" "$O"

cd "$O"
[ "$(jq length nodes.json)" -gt 0 ] || die "the snapshot has no nodes"
echo "$label: nodes $(jq 'map(select(.ready == "True")) | length' nodes.json)/$(jq length nodes.json) ready, $(jq -r 'map(.kubelet) | unique | join(",")' nodes.json)"
echo "  volume claims $(jq 'map(select(.phase == "Bound")) | length' pvc.json)/$(jq length pvc.json) bound, helm releases $(jq 'map(select(.status == "deployed")) | length' helm.json)/$(jq length helm.json) deployed, helm values $(wc -l <helm-values.txt | tr -d ' ')"
echo "  pods not ready $(jq 'map(select(.phase != "Succeeded" and .ready != true)) | length' pods.json)/$(jq length pods.json)"
