# Fresh installation

## Differences between v2 and v3

| Item | v2 | v3 |
| --- | --- | --- |
| Data folder | `/var/lib/embedded-cluster` | `/var/lib/itrs-analytics` |
| `--data-dir /mnt/data` | Data in `/mnt/data` | Data in `/mnt/data/itrs-analytics` |
| Air gap option | `--airgap-bundle itrs-analytics.airgap` | `--airgap` |
| IAX config | Set after the installation, with `kots` in the `kotsadm` pod | A `--config-values` file for the installer |
| Other controllers | Join after the installation, before IAX | Join while the installer waits (`--node`) |
| High availability | On when the third controller joins | On with three controllers |

v3 computes the config defaults before the cluster exists. Thus a default that reads the cluster, for example the node count or the storage class, can be empty or zero. Compare the Helm values with a v2 cluster when the test is about sizing.

## Duration

Measured on `r1.2xlarge` VMs with an air gap bundle:

| Step | Time |
| --- | --- |
| v2: first controller | 8 minutes |
| v2: second controller | 2 to 3 minutes |
| v2: third controller, with high availability | 9 minutes |
| v3: one node, with IAX | 21 to 27 minutes |

## What is not proved

- `install-v3.sh` with three controllers. The Replicated documentation gives the `--node` option and the join commands, but we did not run them. If a step fails, compare the log with the documentation before you blame the release.
- A custom data folder, RHEL, and linkerd.

## Start again on the same host

On v3, `./itrs-analytics reset --force` in the bundle folder removes the cluster and restarts the host. Run it as a job, and wait until the host answers. On CMX, new VMs are cleaner than a reset.
