#!/usr/bin/env bash
# Tests for the ec-* skills. They run the real scripts on Linux with a fake ssh, kubectl, and installer.
# On macOS: docker run --rm -v "$PWD:/repo:ro" IMAGE bash /repo/tests/ec-skills/run.sh
#   IMAGE needs bash, jq, perl, python3, tar, and util-linux.
set -uo pipefail
TESTS=$(cd "$(dirname "$0")" && pwd -P); S=$TESTS/../../skills
[ "$(uname)" = Linux ] || { echo "run this on Linux"; exit 2; }
T=$(mktemp -d); export T TESTS
export PATH=$TESTS/bin:$PATH EC_TEST_HOME=$T/home EC_PAUSE=0
trap 'rm -rf "$T"' EXIT
H=$S/ec-test-hosts/scripts L=$S/ec-run-lifecycle/scripts V=$S/ec-verify-cluster/scripts
pass=0 fail=0
ok() { if [ "$2" = "$3" ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL: $1: expected '$3', got '$2'"; fi; }
has() { if grep -qF -- "$3" <<<"$2"; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL: $1: no '$3' in:"; sed 's/^/    /' <<<"$2" | tail -15; fi; }
hasnt() { if grep -qF -- "$3" <<<"$2"; then fail=$((fail + 1)); echo "FAIL: $1: found '$3'"; else pass=$((pass + 1)); fi; }

# Cluster state
mkdir -p "$T/k8s" "$T/data/k0s/pki" "$T/data/itrs-analytics/k0s/pki"; touch "$T/data/k0s/pki/admin.conf"
# env.sh puts the bin folder of the cluster first in PATH, so the fakes must be there.
ln -s "$TESTS/bin" "$T/data/bin"; ln -s "$TESTS/bin" "$T/data/itrs-analytics/bin"
printf 'kotsadm iax-1 1/1 Running\nkotsadm job-1 0/1 Completed\n' >"$T/k8s/pods.txt"
printf 'kotsadm   iax   1   superseded\nkotsadm   iax   2   deployed\nkotsadm   admin-console   1   deployed\n' >"$T/k8s/helm.txt"
echo '{"items":[{"metadata":{"namespace":"a","name":"d1","uid":"u1"},"spec":{"volumeName":"v1"},"status":{"phase":"Bound"}},{"metadata":{"namespace":"a","name":"e1","uid":"u2","ownerReferences":[{"kind":"Pod"}]},"spec":{"volumeName":"v2"},"status":{"phase":"Bound"}}]}' >"$T/k8s/pvc.json"
echo '{"items":[{"metadata":{"name":"v1","uid":"x"},"spec":{"claimRef":{"namespace":"a","name":"d1"},"local":{"path":"/p"}},"status":{"phase":"Bound"}}]}' >"$T/k8s/pv.json"
echo '{"items":[{"metadata":{"name":"kotsadm","uid":"n1"}}]}' >"$T/k8s/ns.json"
echo '{"items":[{"metadata":{"name":"n1","labels":{"role":"x","embedded-cluster.replicated.com/app-channel-sequence":"6"}},"spec":{},"status":{"nodeInfo":{"kubeletVersion":"v1.34"},"conditions":[{"type":"Ready","status":"True"}]}}]}' >"$T/k8s/nodes.json"
echo '{"items":[{"metadata":{"namespace":"a","name":"iax-5d8f9c7b6d-abcde"},"spec":{"containers":[{"name":"c","image":"i","resources":{"requests":{"cpu":"1"}}}]},"status":{"phase":"Running","containerStatuses":[{"ready":true,"restartCount":0,"state":{}}]}}]}' >"$T/k8s/pods.json"
echo '{"replicas":3,"adminPassword":"hunter2"}' >"$T/k8s/values.json"
echo '[{"id":"other","name":"somebody-else","status":"running"}]' >"$T/vms.json"

# Hosts, commands, and jobs
echo "[$SECONDS s] Hosts, commands, and jobs"
for h in a1 a2 a3; do "$H/add-host.sh" --work-dir "$T/w/$h" r1 $h $h >/dev/null || fail=$((fail + 1)); printf '%s' "$T/data" >"$T/dd"; mkdir -p "$T/w/$h"; cp "$T/dd" "$T/w/$h/data-dir"; done
touch "$T/down-bad"; "$H/add-host.sh" r1 bad bad 2>/dev/null; ok "a host without SSH is refused" $? 2
hasnt "and is not in the list" "$(cat "$T/home/r1/hosts.tsv")" bad
"$H/host-run.sh" r1 a1 'echo out; exit 7' >"$T/o"; ok "one host passes on the exit code" "$? $(cat "$T/o")" "7 out"
"$H/host-run.sh" r1 nohost true 2>/dev/null; ok "an unknown host is an error" $? 2
o=$("$H/host-run.sh" --root r1 all 'echo "$W"; [ "${W##*/}" != a2 ]'); ok "many hosts: exit 1 if one fails" $? 1; has "many hosts: name and code" "$o" "### a2 (rc=1)"
echo hi >"$T/f"; "$H/host-put.sh" r1 a1,a2 "$T/f"; ok "host-put copies" "$(cat "$T/w/a2/f")" hi
"$H/host-job.sh" r1 a1 j1 'echo one; sleep 1; echo "it'\''s \"two\" $HOME"; exit 3' >/dev/null
o=$("$H/host-watch.sh" --until one r1 a1 j1); ok "watch stops at the pattern" $? 3
o=$("$H/host-watch.sh" r1 a1 j1); ok "watch reports a failed job" $? 1; has "watch continues after the pattern" "$o" "it's \"two\""; hasnt "and does not repeat lines" "$o" "one"
"$H/host-job.sh" r1 a1 j2 'sleep 30' >/dev/null; "$H/host-job.sh" r1 a1 j2 'true' 2>/dev/null; ok "a running job is not replaced" $? 3
kill -9 "$(cat "$T/w/a1/jobs/j2.pid")"; o=$("$H/host-watch.sh" r1 a1 j2); ok "watch sees a dead job" $? 5
"$H/host-job.sh" r1 a1 j3 'sleep 30' >/dev/null; echo old >"$T/w/a1/jobs/j3.boot"; "$H/host-watch.sh" r1 a1 j3 >/dev/null; ok "watch sees a restart" $? 4; kill -9 "$(cat "$T/w/a1/jobs/j3.pid")"
"$H/host-job.sh" r1 a1 j1 'echo again' >/dev/null; o=$("$H/host-watch.sh" r1 a1 j1); ok "a new job does not show the old result" $? 0; has "new job, new log" "$o" again
ok "health" "$("$H/health.sh" r1 a1)" "3/3 0"
echo 'x bad 0/1 CrashLoopBackOff' >>"$T/k8s/pods.txt"; o=$("$H/health.sh" r1 a1); ok "a bad pod is not healthy" "$? $o" "1 3/3 1"; sed -i '$d' "$T/k8s/pods.txt"

# CMX VMs, network, and bundles
echo "[$SECONDS s] CMX VMs, network, and bundles"
o=$("$H/create-vms.sh" r2 b 3 "Test" 2>/dev/null); ok "create three VMs" "$(wc -l <<<"$o")" 3; has "host names" "$o" "b3 "
sed -i "s#/opt/ec-test#$T/w/b#" "$T/home/r2/hosts.tsv"
"$H/create-vms.sh" r2 b 1 "Test" >/dev/null 2>&1; ok "a role is used once" $? 2
o=$("$H/network.sh" r2 b1 airgap); ok "close the network" $? 0; has "all VMs of the network are checked" "$o" "b3: CLOSED"
"$H/network.sh" r2 b1 open >/dev/null; "$H/network.sh" r2 b1 check >/dev/null; ok "an open network fails the check" $? 1
"$H/network.sh" r1 a1 airgap 2>/dev/null; ok "no policy for a host that is not on CMX" $? 2
touch "$T/net-airgap" "$T/down-localhost"; "$H/network.sh" r2 b1 check >/dev/null; ok "a lost connection is not a closed network" $? 1; rm "$T/net-airgap" "$T/down-localhost"
o=$("$H/fetch-bundle.sh" --airgap r2 b1 ecv3 3.0.0+p1 2>&1); ok "fetch an air gap bundle" $? 0
ok "the bundle is extracted" "$(ls "$T/w/b/b/3.0.0+p1")" "$(printf 'itrs-analytics\nlicense.yaml')"; ok "the network is closed again" "$(ls "$T" | grep -c net-airgap)" 1
hasnt "the license ID is not shown" "$o" LICENSE-1; ok "or left on the host" "$(grep -rl LICENSE-1 "$T/w/b" | wc -l)" 0
"$H/wait-build.sh" ecv3 3.0.0 >/dev/null; ok "built" $? 0; "$H/wait-build.sh" ecv3 3.0.1 2>/dev/null; ok "failed build" $? 2; "$H/wait-build.sh" ecv3 9 2>/dev/null; ok "no such release" $? 2
"$H/delete-vms.sh" --list r2 >/dev/null; ok "--list deletes nothing" "$(jq length "$T/vms.json")" 4
"$H/delete-vms.sh" r2 >/dev/null; ok "delete only the VMs of the run" "$(jq -r '.[].id' "$T/vms.json")" other

# Installation
echo "[$SECONDS s] Installation"
rm -f "$T/net-airgap"; echo '{"a":1}' >"$T/cfg"
"$H/fetch-bundle.sh" r1 a1 ecv3 3.0.0 >/dev/null 2>&1
mv "$T/data/k0s" "$T/k0s-v2"; touch "$T/data/itrs-analytics/k0s/pki/admin.conf"
"$L/install-v3.sh" --airgap r1 a1 3.0.0 "$T/cfg" >/dev/null 2>&1; ok "air gap needs a closed network" $? 2
o=$("$L/install-v3.sh" --data-dir "$T/data" r1 a1,a2,a3 3.0.0 "$T/cfg" 2>&1); ok "fresh v3, three hosts" $? 0; has "v3 is done" "$o" "DONE: v3 3.0.0 on 3 hosts, health 3/3 0"
has "v3 gets the nodes" "$(cat "$T/installer.log")" '--node {"count":3,"roles":["controller"]}'; has "a3 joins" "$(cat "$T/installer.log")" "node join"; hasnt "the token is hidden" "$o" SECRETTOKEN
ok "a private password" "$(stat -c %a "$T/home/r1/console-password")" 600; hasnt "the password is hidden" "$o" "$(cat "$T/home/r1/console-password")"
"$L/install-v3.sh" r1 a1,a2 3.0.0 "$T/cfg" >/dev/null 2>&1; ok "two controllers are refused" $? 2
rm -rf "$T/data/itrs-analytics/k0s"; mv "$T/k0s-v2" "$T/data/k0s"
o=$("$L/install-v2.sh" --data-dir "$T/data" r1 a1,a2,a3 3.0.0 "$T/cfg" 2>&1); ok "fresh v2, three hosts" $? 0; has "v2 is done" "$o" "DONE: v2 3.0.0 on 3 hosts"
ok "v2 gets the config" "$(cat "$T/v2-config")" '{"a":1}'; ok "two joins" "$(grep -c 'join 10.0.0.1:30000 JOINTOKEN --yes' "$T/installer.log")" 2

# Conversion and upgrade
echo "[$SECONDS s] Conversion and upgrade"
plan() { rm -f "$T/failed" "$T/nodes" "$T/installer.log" "$T/convert"; printf '%s\n' "$@" >"$T/plan"; }
up() { o=$("$L/upgrade.sh" "$@" 2>&1); rc=$?; }
calls() { grep -c ' upgrade ' "$T/installer.log"; }
plan ok; up r1 a1,a2,a3 3.0.0; ok "clean upgrade" $rc 0; has "no workarounds" "$o" "Workarounds: none"
plan seaweedfs role ok; touch "$T/convert"; up r1 a1,a2,a3 3.0.0; ok "conversion with two failures" $rc 0; ok "three attempts" "$(calls)" 3
ok "two node upgrades" "$(grep -c 'node upgrade' "$T/installer.log")" 2; has "report 1" "$o" "attempt 1, seaweedfs-timeout"; has "report 2" "$o" "deleted the cluster role binding replicated-rolebinding"
ok "the binding is deleted" "$(ls "$T" | grep -c old-binding)" 0; ok "and saved" "$(cat "$T/home/r1/evidence/replicated-rolebinding.yaml")" "kind: ClusterRoleBinding"; hasnt "no token in the evidence" "$(cat "$T"/home/r1/evidence/*.log)" SECRETTOKEN
plan push disk ok; up r1 a1,a2,a3 3.0.0; ok "push error, then disk latency" $rc 0; has "last flags" "$(tail -1 "$T/installer.log")" "--force --ignore-host-preflights"
plan disk; up r1 a1 3.0.0; ok "disk latency without --force stops" $rc 1; has "as unknown" "$o" "unknown failure"
plan push disk2; up r1 a1 3.0.0; ok "two failed host checks stop" $rc 1; hasnt "the checks stay on" "$(cat "$T/installer.log")" "ignore-host-preflights"
plan x ok; touch "$T/failed"; sed -i 1d "$T/plan"; echo ok >"$T/plan"; printf 'ok\nok\n' >"$T/plan"; up r1 a1 3.0.0; ok "refused, then --force" $rc 0; has "refused" "$o" "attempt 1, refused"
plan die ok; up r1 a1 3.0.0; ok "installer died" $rc 0; hasnt "continues without --force" "$(tail -1 "$T/installer.log")" "--force"
plan killed ok; up r1 a1 3.0.0; ok "installer killed" $rc 0; has "killed is a known failure" "$o" "attempt 1, installer-died"; hasnt "continues without --force" "$(tail -1 "$T/installer.log")" "--force"
plan new ok; up r1 a1 3.0.0; ok "unknown failure stops" $rc 1; ok "after one attempt" "$(calls)" 1
plan seaweedfs ok; up --no-workarounds r1 a1 3.0.0; ok "--no-workarounds stops" $rc 1; ok "after one attempt" "$(calls)" 1
plan push push push ok; up r1 a1 3.0.0; ok "the third time stops" $rc 1; has "third time" "$o" "occurred three times"
"$L/upgrade.sh" r1 a1 9.9.9 >/dev/null 2>&1; ok "no bundle" $? 2
"$L/inject.sh" r1 a1 kill up- 'Upgrade complete' >/dev/null; sleep 2; ok "injection ignores old logs" "$(ls "$T/w/a1/jobs" | grep -c injected.txt)" 0
plan ok; up r1 a1 3.0.0; sleep 1; has "injection sees the new log" "$(cat "$T/w/a1/jobs/injected.txt")" "kill at"

# Proof
echo "[$SECONDS s] Proof"
o=$("$V/snapshot.sh" r1 a1 before 2>&1); ok "snapshot" $? 0; has "snapshot summary" "$o" "helm releases 2/2 deployed"
hasnt "secrets are hidden" "$(cat "$T/home/r1/snap/before/helm-values.txt")" hunter2; has "values are kept" "$(cat "$T/home/r1/snap/before/helm-values.txt")" "iax replicas=3"
"$V/snapshot.sh" r1 a1 before >/dev/null 2>&1; ok "a label is used once" $? 2
sed -i '/admin-console/d' "$T/k8s/helm.txt"; sed -i 's/"uid":"u2"/"uid":"u9"/' "$T/k8s/pvc.json"; sed -i 's/sequence":"6"/sequence":"7"/' "$T/k8s/nodes.json"; "$V/snapshot.sh" r1 a1 good >/dev/null 2>&1
o=$("$V/compare.sh" r1 before good 2>&1); ok "expected changes pass" $? 0; has "result" "$o" "RESULT: kept"
for c in 's/"uid":"u1"/"uid":"u7"/ pvc.json volume' 's/"role":"x"/"role":"y"/ nodes.json label' 's/"uid":"n1"/"uid":"n9"/ ns.json namespaces' 's/2   deployed/2   failed/ helm.txt helm' 's/"ready":true/"ready":false/ pods.json pods'; do
  # shellcheck disable=SC2086
  f=$(awk '{print $(NF-1)}' <<<"$c") w=${c##* }; e=${c% "$f" *}
  cp "$T/k8s/$f" "$T/keep"; sed -i "$e" "$T/k8s/$f"; cmp -s "$T/keep" "$T/k8s/$f" && echo "FAIL: the test changed nothing in $f"
  "$V/snapshot.sh" r1 a1 "bad-$w" >/dev/null 2>&1; o=$("$V/compare.sh" r1 before "bad-$w" 2>&1); ok "a lost or changed $w fails" $? 1; has "$w" "$o" "FAIL |"
  cp "$T/keep" "$T/k8s/$f"
done
"$V/compare.sh" --values r1 before good >/dev/null; ok "same values" $? 0
echo '{"replicas":0}' >"$T/k8s/values.json"; "$V/snapshot.sh" r1 a1 zero >/dev/null 2>&1; o=$("$V/compare.sh" --values r1 before r1:zero); ok "changed values" $? 1; has "shows the value" "$o" "> iax replicas=0"
mkdir "$T/p"; printf '1000,ip1,200,200,200\n1000,ip2,200,200,200\n1005,ip1,000,200,200\n1005,ip2,200,200,200\n1010,ip1,503,503,200\n1010,ip2,000,200,200\n1015,ip1,302,200,401\n1015,ip2,302,200,200\n' >"$T/p/x.csv"
o=$(python3 -I "$V/outage.py" "$T/p" 1000 1019); has "web console outage" "$o" "web console: down 5 s in total"; has "sign-in stays up" "$o" "sign-in: down 0 s"; has "one node" "$o" "through ip1: down web console 10 s, sign-in 5 s, Kubernetes API 0 s"
python3 -I "$V/outage.py" "$T/p" 5000 6000 2>/dev/null; ok "no data is an error" $? 1

echo "passed $pass, failed $fail"; [ "$fail" = 0 ]
