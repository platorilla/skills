---
name: ec-test-hosts
description: >
  Prepare and control test hosts for an IAX Embedded Cluster: create or delete CMX
  VMs, add an existing SSH host such as EC2, run commands and long jobs on hosts,
  open or close the network, and download IAX bundles. Use when a test needs hosts,
  or before `ec-run-lifecycle` and `ec-verify-cluster`.
argument-hint: "RUN"
---

# Test hosts for Embedded Cluster

## Preflight

Do each check below before the work starts. Do a check that has a condition only when its condition is true. If a check fails, stop before the work starts. Give the user the check, its error text, and its fix. `/gino-skills:check` shows the state of each skill on this surface.

| Check | Pass when | Fix |
| --- | --- | --- |
| replicated, only when the run uses CMX VMs or downloads a bundle | `command -v replicated` succeeds. | Run the skill in Claude Code on a machine with the Replicated CLI. |
| jq | `command -v jq` succeeds. | Install `jq`, for example with `brew install jq`. |

A **run** is one test. Its name has only `a-z`, `0-9`, and `-`. The scripts keep the host list, the SSH key, the logs, and the snapshots of a run in `~/.local/state/ec-test/RUN/`. A later session can continue the run.

All scripts are in `scripts/`, relative to this file. Run them with their full path. The first lines of each script give its options and exit codes.

If the command sandbox is on, run the scripts outside it. SSH and the `replicated` CLI do not work in the sandbox.

## Get the hosts

CAUTION: Use these scripts only on test hosts. The jobs run as root.

1. To use CMX, ask the user for one approval. Give the number of VMs, the instance type, the lifetime, and the reason. The approval also covers the deletion of these VMs.
2. After the approval, create each group of VMs:

   ```sh
   scripts/create-vms.sh RUN ROLE COUNT "MODEL"
   ```

   MODEL is your model name. COUNT 3 and ROLE `a` give the hosts `a1`, `a2`, and `a3` on one network. The default is `r1.2xlarge`, 250 GB, 24 hours, and Ubuntu 22.04.
3. To use a host that exists, add it:

   ```sh
   scripts/add-host.sh --user USER --key FILE --work-dir DIR RUN NAME ADDRESS
   ```

   If `/opt` has less than 25 GB free, set `--work-dir` to a folder on a larger disk. An air gap bundle has 8 to 11 GB, and the download needs that space two times.

The step is complete when each script prints the host names.

## Get the bundle

1. If the air gap bundle is new, wait for its build: `scripts/wait-build.sh CHANNEL VERSION`.
2. Download the bundle to the first controller:

   ```sh
   scripts/fetch-bundle.sh [--airgap] RUN HOST CHANNEL VERSION
   ```

   With `--airgap`, the script opens the network of a CMX VM for the download. Then it closes the network and checks each VM on it.

To publish a release is not part of this skill. It needs its own approval.

## Work on the hosts

| To do this | Use |
| --- | --- |
| Run a short command. HOSTS is `all` or `a1,a2`. | `host-run.sh [--root] RUN HOSTS 'command'` |
| Run `kubectl` or `helm` on a controller | `host-run.sh --cluster RUN HOST 'kubectl get nodes'` |
| Start a command that takes more than one minute | `host-job.sh RUN HOST JOB 'command'` |
| Follow a job. The exit code tells if it ended, died, or stalled. | `host-watch.sh RUN HOST JOB` |
| Copy files to the work folder | `host-put.sh RUN HOSTS FILE...` |
| Open or close the network, or check that it is closed | `network.sh RUN HOSTS open\|airgap\|check` |
| Wait until all nodes and pods are ready | `health.sh --wait 600 RUN HOST` |

- Use a job for each installer command. A lost connection stops a command, but not a job.
- Run `host-watch.sh` in the background. It ends when the job ends.
- To open a port of a CMX VM in a browser, give one protocol only: `replicated vm port expose ID --port 30000 --protocol https`. With more protocols, the address answered with 503.
- For a host that is not a CMX VM, close the network yourself, then use `check`.

## Delete the VMs

1. Copy the results that you need. The run folder stays, but the disks of the VMs do not.
2. Show the list: `scripts/delete-vms.sh --list RUN`.
3. Delete the VMs: `scripts/delete-vms.sh RUN`. The script deletes only the VMs that it created for this run.

The step is complete when the script prints `deleted`. Tell the user if a VM still exists.
