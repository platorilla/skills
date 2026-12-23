# Conversion from v2 to v3

CAUTION: A conversion has no way back. After `Starting v2 to v3 migration` appears in the log, the only path is forward.

## Before the conversion

1. Make sure that each host uses cgroup v2. `stat -fc %T /sys/fs/cgroup` prints `cgroup2fs`. v3 stops on cgroup v1, and no option skips this check.
2. If a host uses cgroup v1, change one host at a time. Wait for a healthy cluster after each restart. On our VMs, one host took 4 to 5 minutes.
3. If the cluster has three or more controllers, make sure that high availability is on:

   ```sh
   kubectl get installations.embeddedcluster.replicated.com -o jsonpath='{.items[-1:].spec.highAvailability}'
   ```

4. To check a host before the conversion, extract the v3 bundle on it. Then run `./itrs-analytics install run-preflights --license license.yaml` as root.

## What the script does

1. It starts `upgrade --headless --yes` on the first controller. The installer converts the cluster in about 20 seconds, then upgrades this host.
2. The installer prints the commands for the other hosts, and waits. The script runs them on one host at a time: download from the first controller, extract, `node upgrade`.
3. The installer upgrades the infrastructure, then IAX.

Between two hosts, pods on the hosts that are still on v2 stay in `ImagePullBackOff`. This is correct. They cannot pull the v3 images. The upgrade of the host corrects them, so the script does not wait for a healthy cluster there.

## What changes, and what does not

- Kept: the volumes, the data, the namespaces, the node labels, the data folder, and the node port range.
- The worker profile comes from the v3 release, not from the v2 cluster.
- The pod logs move to `/var/log/pods`.
- The Helm releases `admin-console` and `embedded-cluster-operator` go away.

## Duration

One conversion of three controllers in air gap took 51 minutes, with two failures and three more attempts. The web console was down for 55 seconds, and the sign-in page for 105 seconds. The Kubernetes API was not down.
