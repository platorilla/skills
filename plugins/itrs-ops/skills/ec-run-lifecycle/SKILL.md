---
name: ec-run-lifecycle
description: >
  Run the Embedded Cluster lifecycle of IAX on test hosts without a console: fresh
  v2 or v3 installation, conversion from v2 to v3, upgrade from v3 to v3, and
  failure injection. Use for a scripted, air gap, or multi-node test of v2 or v3.
argument-hint: "install-v2 | install-v3 | convert | upgrade"
---

# Embedded Cluster lifecycle on test hosts

## Preflight

Do each check below before the work starts. Do a check that has a condition only when its condition is true. If a check fails, stop before the work starts. Give the user the check, its error text, and its fix. `/gino-skills:check` shows the state of each skill on this surface.

| Check | Pass when | Fix |
| --- | --- | --- |
| skill `itrs-ops:ec-test-hosts` | The skill list of this session has `itrs-ops:ec-test-hosts`. | Switch on the `itrs-ops` plugin. |
| jq | `command -v jq` succeeds. | Install `jq`, for example with `brew install jq`. |

- **Conversion**: the one-time move from v2 to v3. It has no way back.
- **Upgrade**: a move from one v3 version to a later one.

CAUTION: Run this skill only on test clusters. If the cluster belongs to a customer, stop and tell the user. The customer procedure is not decided.

The hosts and the bundle come from the `itrs-ops:ec-test-hosts` skill. All scripts are in `scripts/`, relative to this file. HOSTS has the first controller first, for example `a1,a2,a3`. Use one controller, or three or more.

If the command sandbox is on, run the scripts outside it. Run each script in the background, because it takes 20 to 60 minutes.

## Steps

1. Make sure that the first controller has the bundle of VERSION (`fetch-bundle.sh`).
2. For an installation, ask the user for the IAX config file if you do not have one. It must be a `ConfigValues` file for this IAX version. v3 stops on an item that the release does not define.
3. For a conversion or an upgrade, record the state first with the `itrs-ops:ec-verify-cluster` skill: a snapshot, the markers, and the probe.
4. Read the reference file for the operation. Then run its script.

   | Operation | Script | Read first |
   | --- | --- | --- |
   | Fresh v2 | `install-v2.sh [--airgap] [--data-dir DIR] RUN HOSTS VERSION CONFIG` | [install.md](references/install.md) |
   | Fresh v3 | `install-v3.sh [--airgap] [--data-dir DIR] RUN HOSTS VERSION CONFIG` | [install.md](references/install.md) |
   | Conversion | `upgrade.sh RUN HOSTS VERSION` | [convert.md](references/convert.md) |
   | Upgrade | `upgrade.sh RUN HOSTS VERSION` | [upgrade.md](references/upgrade.md) |

5. Read the last lines of the output. `DONE` means that IAX is healthy. `STOPPED` or `ERROR` means that you must read the files in `evidence/` of the run folder.
6. After a conversion or an upgrade, compare the state with the `itrs-ops:ec-verify-cluster` skill.
7. Give the user the time, the number of attempts, each workaround, and the result of the comparison.

The work is complete when the user has all four items of step 7. A run that needed a workaround is not a clean pass. Say so.

## Known failures

`upgrade.sh` knows six failures. It saves the evidence, applies the workaround, and tries again. It stops on an unknown failure, or when one failure occurs three times.

- If the failure is the subject of the test, use `--no-workarounds`. The script then stops at the first failure.
- Before you explain a failure to the user, read [known-failures.md](references/known-failures.md). It gives the cause, the workaround, and the version where we saw each failure.

## Failure injection

To test how an installer recovers, arm the failure before you start the operation:

```sh
scripts/inject.sh RUN HOST kill up- 'Removed v2 service file'
scripts/inject.sh RUN HOST power-cut node-upgrade 'Copying new k0s binary'
```

`kill` stops the installer when the line appears in the log of a job. `power-cut` restarts the host without a clean shutdown. The argument before the pattern is the start of the job name:

| Job | Started by |
| --- | --- |
| `v2-install`, `v2-join`, `v2-deploy` | `install-v2.sh` |
| `v3-install`, `node-join` | `install-v3.sh` |
| `up-` | `upgrade.sh`, on the first controller |
| `node-upgrade` | `upgrade.sh`, on each other host during a conversion |
