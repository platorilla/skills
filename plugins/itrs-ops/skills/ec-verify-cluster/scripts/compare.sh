#!/usr/bin/env bash
# Compare two snapshots.
# Usage: compare.sh [--values] RUN BEFORE AFTER
#   Without --values: the same cluster before and after. Exit 1 when a volume, a namespace, a label,
#     or a Helm release is lost, or when a pod is not ready.
#   With --values: the Helm values and the container resources of two clusters, for example v2 and v3.
#     Exit 1 when they differ. A label of another run has the form OTHERRUN:LABEL.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

values=0; [ "${1:-}" = --values ] && { values=1; shift; }
use_run "${1:-}"
path_of() {
  local r=$RUN l=$1
  [[ $l == *:* ]] && { r=${l%%:*}; l=${l#*:}; }
  need_label "$l"; [ -s "$EC_HOME/$r/snap/$l/nodes.json" ] || die "no snapshot '$l' in the run '$r'"
  echo "$EC_HOME/$r/snap/$l"
}
A=$(path_of "${2:?before}"); Z=$(path_of "${3:?after}")

if [ $values = 1 ]; then
  resources() {
    # Remove the generated parts of a pod name, so that the same workload has the same name.
    jq -r '.[] | (.name | sub("-[a-f0-9]{8,10}-[a-z0-9]{5}$"; "") | sub("-[a-z0-9]{5}$"; "")) as $w
      | .resources[] | "\($w)/\(.name) \(.resources | tojson)"' "$1/pods.json" | sort -u
  }
  echo "== helm values (< before, > after)"; rc=0
  diff "$A/helm-values.txt" "$Z/helm-values.txt" || rc=1
  echo "== container resources (< before, > after)"
  diff <(resources "$A") <(resources "$Z") || rc=1
  [ $rc = 1 ] || echo "no difference"
  exit $rc
fi

[ "$(jq length "$A/pvc.json")" -gt 0 ] || die "the first snapshot has no volume claims, so the comparison proves nothing"
all() { jq -rn --slurpfile a "$A/$1" --slurpfile z "$Z/$1" "def by(f): map({key: f, value: .}) | from_entries; $2"; }
bad=0
# Print a line. The first word of the result is ok or FAIL.
check() { local r; r=$(all "$2" "$3"); echo "${r%% *} | $1: ${r#* }"; [ "${r%% *}" = ok ] || bad=1; }

check "volume claims" pvc.json '
  ($a[0] | map(select(.ephemeral | not)) | by("\(.ns)/\(.name)")) as $x | ($z[0] | by("\(.ns)/\(.name)")) as $y
  | [$x | to_entries[] | select($y[.key].uid != .value.uid or $y[.key].pv != .value.pv) | .key] as $lost
  | "\(if $lost == [] then "ok" else "FAIL" end) \($x | length) before, lost or replaced \($lost), ephemeral claims not compared \($a[0] | map(select(.ephemeral)) | length)"'
check "volumes" pv.json '
  ($z[0] | by(.name)) as $y | [$a[0][] | select($y[.name] != null and $y[.name].path != .path) | .name] as $moved
  | [$z[0][] | select(.phase != "Bound") | .claim] as $free
  | "\(if $moved == [] then "ok" else "FAIL" end) path changed \($moved), not bound after \($free)"'
check "namespaces" namespaces.json '
  ($a[0] | by(.name)) as $x | ($z[0] | by(.name)) as $y
  | [$x | to_entries[] | select($y[.key].uid != .value.uid) | .key] as $lost
  | "\(if $lost == [] then "ok" else "FAIL" end) lost or replaced \($lost), new \([$y | keys[] | select($x[.] == null)])"'
check "node labels" nodes.json '
  ($z[0] | by(.name)) as $y
  | [$a[0][] | .name as $n | .labels | to_entries[] | select(($y[$n].labels // {})[.key] != .value)
     | {key, text: "\($n) \(.key): \(.value) to \(($y[$n].labels // {})[.key])"}] as $diff
  # The installer updates its own labels, for example the sequence number of the release.
  | ($diff | map(select(.key | startswith("embedded-cluster.replicated.com/") | not) | .text)) as $ours
  | "\(if $ours == [] then "ok" else "FAIL" end) lost or changed \($ours), labels of the installer \($diff | map(.text) - $ours)"'
check "nodes ready" nodes.json '
  [$z[0][] | select(.ready != "True") | .name] as $d
  | "\(if $d == [] and ($a[0] | length) == ($z[0] | length) then "ok" else "FAIL" end) \($z[0] | length) of \($a[0] | length), not ready \($d), kubelet \($a[0] | map(.kubelet) | unique) to \($z[0] | map(.kubelet) | unique)"'
check "helm releases" helm.json '
  ($a[0] | by("\(.ns)/\(.name)")) as $x | ($z[0] | by("\(.ns)/\(.name)")) as $y
  # The conversion removes these two releases of v2.
  | [$x | keys[] | select($y[.] == null) | select(test("/(admin-console|embedded-cluster-operator)$") | not)] as $lost
  | [$z[0][] | select(.status != "deployed") | "\(.ns)/\(.name)=\(.status)"] as $broken
  | "\(if $lost == [] and $broken == [] then "ok" else "FAIL" end) lost \($lost), not deployed \($broken), new \([$y | keys[] | select($x[.] == null)])"'
check "pods" pods.json '
  [$z[0][] | select(.phase != "Succeeded" and .ready != true) | "\(.ns)/\(.name) \(.phase)"] as $d
  | "\(if $d == [] then "ok" else "FAIL" end) not ready \($d)"'

for f in node-port-range.txt data-dir.txt; do
  if cmp -s "$A/$f" "$Z/$f"; then echo "ok | ${f%.txt}: $(tr '\n' ' ' <"$Z/$f")"
  else echo "FAIL | ${f%.txt}: $(tr '\n' ' ' <"$A/$f")to $(tr '\n' ' ' <"$Z/$f")"; bad=1; fi
done
echo "info | cgroup: $(cat "$A/cgroup.txt") to $(cat "$Z/cgroup.txt")"
echo "info | kubelet settings before: $(jq -c 'map(del(.node)) | unique' "$A/kubelet.json")"
echo "info | kubelet settings after:  $(jq -c 'map(del(.node)) | unique' "$Z/kubelet.json")"
echo "info | worker profiles: $(jq -c 'map(.name)' "$A/worker-profiles.json") to $(jq -c 'map(.name)' "$Z/worker-profiles.json")"
if [ $bad = 0 ]; then echo "RESULT: kept"; else echo "RESULT: NOT kept"; fi
exit $bad
