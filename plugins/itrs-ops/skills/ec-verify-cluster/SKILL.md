---
name: ec-verify-cluster
description: >
  Prove what an IAX Embedded Cluster test kept or changed: snapshots before and
  after, marker data in each data store, measured downtime, and a comparison of
  Helm values between two clusters. Use before and after a conversion, an upgrade,
  or a restart, and to compare the sizing of v2 and v3.
argument-hint: "before | after | compare-values"
---

# Proof for an Embedded Cluster test

## Preflight

Do each check below before the work starts. Do a check that has a condition only when its condition is true. If a check fails, stop before the work starts. Give the user the check, its error text, and its fix. `/gino-skills:check` shows the state of each skill on this surface.

| Check | Pass when | Fix |
| --- | --- | --- |
| skill `itrs-ops:ec-test-hosts` | The skill list of this session has `itrs-ops:ec-test-hosts`. | Switch on the `itrs-ops` plugin. |
| jq | `command -v jq` succeeds. | Install `jq`, for example with `brew install jq`. |

The hosts come from the `itrs-ops:ec-test-hosts` skill. All scripts are in `scripts/`, relative to this file. HOST is a controller. The results are in `~/.local/state/ec-test/RUN/`.

If the command sandbox is on, run the scripts outside it.

CAUTION: `markers.sh write` adds test data to each data store. Use it only on test clusters.

## Before the change

1. Wait for a healthy cluster: `health.sh --wait 600 RUN HOST` of the `itrs-ops:ec-test-hosts` skill. A snapshot of an unhealthy cluster proves nothing.
2. Write the markers: `scripts/markers.sh RUN HOST write`. It writes 1000 rows to Postgres, to each ClickHouse replica, and to Kafka. It also writes one key to etcd and one ConfigMap.
3. Record the state: `scripts/snapshot.sh RUN HOST before`.
4. Start the probe on all nodes: `scripts/probe.sh RUN HOSTS start WEB_HOST`. WEB_HOST is the host name of the web console in the IAX config.

The step is complete when the probe prints `200` or `302` for each node. If it prints `000`, correct WEB_HOST first. Otherwise the report shows an outage that did not occur.

## After the change

1. Wait for a healthy cluster.
2. Check the markers: `scripts/markers.sh RUN HOST check`.
3. Record the state: `scripts/snapshot.sh RUN HOST after`.
4. Compare: `scripts/compare.sh RUN before after`.
5. Measure the downtime: `scripts/probe.sh RUN HOSTS report [FROM_EPOCH] [TO_EPOCH]`.
6. Stop the probe: `scripts/probe.sh RUN HOSTS stop`.

Give the user the two `RESULT` lines, each `FAIL` line, and the downtime. For each `FAIL` line, say if the change is expected, and why.

## Two clusters

To compare the sizing of two clusters, for example v2 and v3, take one snapshot of each. Then compare the Helm values and the container resources:

```sh
scripts/compare.sh --values RUN LABEL_V2 OTHERRUN:LABEL_V3
```

Use the same IAX version, size, and config for the two clusters. Otherwise the output mixes the two causes.

## Limits

- The comparison does not include the claims of ephemeral volumes. They belong to pods, and each upgrade replaces them.
- A snapshot shows `<hidden>` for a value whose name looks secret. The comparison cannot see a change of that value.
- The probe measures the network path from the nodes, not from a user outside the cluster.
