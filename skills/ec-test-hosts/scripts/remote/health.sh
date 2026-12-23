# shellcheck shell=bash
# Runs on a host, after env.sh. Prints "readyNodes/nodes podsNotReady", for example "3/3 0".
n=$(kubectl get nodes --no-headers 2>/dev/null | awk '{t++; if ($2 == "Ready") r++} END {printf "%d/%d", r, t}')
p=$(kubectl get pods -A --no-headers 2>/dev/null |
  awk '$4 != "Completed" && $4 != "Succeeded" {split($3, a, "/"); if (a[1] != a[2] || $4 != "Running") c++} END {print c + 0}')
echo "$n $p"
