# shellcheck shell=bash disable=SC2154
# Runs on a controller, after env.sh. Writes the raw cluster state as a tar stream to stdout.
o=$(mktemp -d); trap 'rm -rf "$o"' EXIT; cd "$o" || exit 9
kubectl get nodes -o json >nodes.json || exit 1
kubectl get ns -o json >namespaces.json
kubectl get pvc -A -o json >pvc.json
kubectl get pv -o json >pv.json
kubectl get pods -A -o json >pods.json
kubectl -n kube-system get cm -o json >configmaps.json
for n in $(kubectl get nodes -o name | cut -d/ -f2); do
  kubectl get --raw "/api/v1/nodes/$n/proxy/configz" >"kubelet-$n.json" 2>/dev/null
done
# Labels only. The data of these secrets holds the chart values.
kubectl get secret -A -l owner=helm --no-headers -o custom-columns=A:.metadata.namespace,B:.metadata.labels.name,C:.metadata.labels.version,D:.metadata.labels.status >helm.txt
mkdir values
helm list -A 2>/dev/null | awk 'NR > 1 {print $1, $2}' | while read -r r ns; do
  helm get values "$r" -n "$ns" -o json >"values/$r.json" 2>/dev/null
done
ps -eo args | grep -oE 'service-node-port-range=[0-9]+-[0-9]+' | sort -u >node-port-range.txt
stat -fc %T /sys/fs/cgroup >cgroup.txt
echo "$DATA" >data-dir.txt
tar -czf - .
